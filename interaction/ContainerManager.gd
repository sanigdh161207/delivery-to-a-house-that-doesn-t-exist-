extends RefCounted

enum Room { BASEMENT_UTILITY, BASEMENT_STORAGE, DUSTY_STORAGE, ATTIC, MASTER_BEDROOM, KITCHEN, OTHER }

const BASEMENT_ROOMS := [Room.BASEMENT_UTILITY,Room.BASEMENT_STORAGE]
const ATTIC_ROOMS := [Room.DUSTY_STORAGE,Room.ATTIC]
const BATTERY_SLOTS := [
	["hall_cupboard","kitchen_cupboard","bedroom_wardrobe","bedroom_drawers","media_cabinet","kitchen_pantry_cabinet"],
	["battery_cellar","supply_locker","supply_0","supply_2","supply_3","cellar_drawers"],
	["attic_cupboard","dusty_drawers","dusty_trunk","observatory_cabinet","observatory_trunk","rafter_trunk"],
]
const ARTIFACT_ROOMS := {
	"mask": [Room.BASEMENT_STORAGE,Room.DUSTY_STORAGE,Room.ATTIC],
	"wine": BASEMENT_ROOMS + ATTIC_ROOMS + [Room.KITCHEN],
	"painting": BASEMENT_ROOMS,
}

const CLUES := {
	"ticket": {
		"rooms": BASEMENT_ROOMS, "title": "Delivery Ticket",
		"symbol": "✉", "symbol_name": "Envelope",
		"text": "Rider copy\nOne pizza for delivery.\nLeave the box on the couch.",
	},
	"playbill": {
		"rooms": [Room.DUSTY_STORAGE], "title": "Torn Playbill",
		"symbol": "☾", "symbol_name": "Crescent",
		"text": "Tonight’s performance\nThe final act has been torn away.",
	},
	"receipt": {
		"rooms": [Room.MASTER_BEDROOM], "title": "Pizzeria Receipt",
		"symbol": "👁", "symbol_name": "Eye",
		"text": "Cash payment received.\nDelivery address left blank.",
	},
}

const LOOT := {
	"tv_note": {
		"title": "TV Frequency", "document": true,
		"text": "Seconds in a minute, ticking away—switch to the frequency where the yellow robes sway.",
	},
	"mask": {
		"title": "Pallid Mask", "text": "A stitch around each eye has been cut. The Mask reveals the entity for three seconds and reverses your movement and look controls while active.",
		"action": "UNSEAL", "after": "Press Q early in a blackout. The three-second glimpse works once per blackout.",
	},
	"wine": {
		"title": "Sealed Wine", "text": "The bottle is warm. You will move 25% faster. The entity will also gain speed.",
		"action": "UNSEAL", "after": "Your legs feel lighter. Something elsewhere picks up its pace.",
	},
	"painting": {
		"title": "Sacred Painting", "text": "The back is scratched where someone tore it off its hook.",
		"after": "You are carrying the painting. Take it to the empty mount in the central hallway.",
	},
	"painting_note": {
		"title": "Observatory Note", "document": true,
		"text": "I took the Sacred Painting down to the basement. It fits the bare hook in the central hall.\nThe last time we hung it, something answered.",
	},
	"basement_key": {"title": "Cellar Key", "text": "A brass key for the locked basement door."},
	"fuse_a": {"title": "Generator Fuse", "text": "Fits one of the two empty generator sockets."},
	"fuse_b": {"title": "Generator Fuse", "text": "Fits one of the two empty generator sockets."},
	"battery": {"title": "Spare Battery", "text": "Enough charge to extend a lit torch cycle."},
	"note": {"title": "Household Note", "text": "When the lights go out, count the steps to the bathroom. Leave the generator running."},
}

static func is_document(item: String) -> bool:
	return CLUES.has(item) or item == "note" or LOOT.get(item,{}).get("document",false)

var slots: Dictionary = {}
var read_clues: Dictionary = {}
var digits: Dictionary = {}
var clue_order: Array = []
var tv_digit_seen := false

func roll_code(rng: RandomNumberGenerator) -> void:
	tv_digit_seen = false
	clue_order = CLUES.keys()
	for index in range(clue_order.size()-1,0,-1):
		var swap := rng.randi_range(0,index)
		var id: String = clue_order[index]
		clue_order[index] = clue_order[swap]
		clue_order[swap] = id
	for id in CLUES:
		digits[id] = str(rng.randi_range(0,9))

func exit_code() -> String:
	var code := ""
	for id in clue_order:
		code += digits[id]
	return code

func document_digit(item: String) -> String:
	return "" if clue_order.is_empty() or item == clue_order[0] else digits.get(item,"")

func sequence_hint() -> String:
	return "First the television. Then %s. Last %s." % [
		CLUES[clue_order[1]].symbol_name,CLUES[clue_order[2]].symbol_name]


func place_tv_note(rng: RandomNumberGenerator, openable: Array) -> void:
	var available := openable.filter(func(key): return slots[key].item.is_empty())
	assert(!available.is_empty(),"No free searchable container for the TV note")
	slots[available[rng.randi_range(0,available.size()-1)]].item = "tv_note"


func register(id: String, title: String, room: Room) -> void:
	assert(!slots.has(id),"Duplicate container: "+id)
	slots[id] = {"title": title, "room": room, "item": "", "resolved": false}

func populate(rng: RandomNumberGenerator, marked_slots: Dictionary = {}) -> void:
	read_clues.clear()
	for slot in slots.values():
		slot.item = ""
		slot.resolved = false
	# Reserve the positions marked on the plans before rolling loose supplies.
	var reserved := {}
	for key in marked_slots:
		var item: String = marked_slots[key]
		slots[key].item = item
		reserved[item] = true
	for id in CLUES:
		if !reserved.has(id):
			_place_loot(id,CLUES[id].rooms,rng)
	for id in ARTIFACT_ROOMS:
		if !reserved.has(id):
			_place_loot(id,ARTIFACT_ROOMS[id],rng)
	for choices in BATTERY_SLOTS:
		var empty: Array = choices.filter(func(key): return slots.has(key) and slots[key].item.is_empty())
		assert(!empty.is_empty(),"No free container for a floor's battery")
		slots[empty[rng.randi_range(0,empty.size()-1)]].item = "battery"
	_place_loot("note",Room.values(),rng)

func _place_loot(item: String, rooms: Array, rng: RandomNumberGenerator) -> void:
	var candidates: Array[String] = []
	for key in slots:
		if slots[key].room in rooms and slots[key].item.is_empty():
			candidates.append(key)
	assert(!candidates.is_empty(),"No free container authored for "+item)
	slots[candidates[rng.randi_range(0,candidates.size()-1)]].item = item

func resolve(id: String) -> String:
	var slot: Dictionary = slots[id]
	var item: String = slot.item
	if item.is_empty() or slot.resolved:
		return ""
	slot.resolved = true
	if CLUES.has(item):
		read_clues[item] = true
	return item

func has_all_clues() -> bool:
	return tv_digit_seen and read_clues.has_all(CLUES.keys())
