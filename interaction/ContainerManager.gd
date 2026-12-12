extends RefCounted

enum Room { BASEMENT_UTILITY, BASEMENT_STORAGE, DUSTY_STORAGE, ATTIC, MASTER_BEDROOM, KITCHEN, OTHER }

const BASEMENT_ROOMS := [Room.BASEMENT_UTILITY,Room.BASEMENT_STORAGE]
const ATTIC_ROOMS := [Room.DUSTY_STORAGE,Room.ATTIC]
const ARTIFACT_ROOMS := {
	"mask": [Room.BASEMENT_STORAGE,Room.DUSTY_STORAGE,Room.ATTIC],
	"wine": BASEMENT_ROOMS + ATTIC_ROOMS + [Room.KITCHEN],
	"painting": BASEMENT_ROOMS + ATTIC_ROOMS,
}

const CLUES := {
	"ticket": {
		"rooms": BASEMENT_ROOMS, "title": "Delivery Ticket", "digit": "4",
		"symbol": "✉", "symbol_name": "Envelope",
		"text": "Rider copy\nOne pizza for delivery.\nLeave the box on the couch.",
	},
	"playbill": {
		"rooms": [Room.DUSTY_STORAGE], "title": "Torn Playbill", "digit": "2",
		"symbol": "☾", "symbol_name": "Crescent",
		"text": "Tonight’s performance\nThe final act has been torn away.",
	},
	"receipt": {
		"rooms": [Room.MASTER_BEDROOM], "title": "Pizzeria Receipt", "digit": "7",
		"symbol": "👁", "symbol_name": "Eye",
		"text": "Cash payment received.\nDelivery address left blank.",
	},
}

const LOOT := {
	"mask": {
		"title": "Pallid Mask", "text": "The cloth around the mask is stitched shut. Someone sewed the two directions backward.",
		"action": "UNSEAL", "after": "Press F as a blackout begins to reveal the entity for three seconds. Movement is reversed in darkness.",
	},
	"wine": {
		"title": "Sealed Wine", "text": "The bottle is warm. Drag marks lead away from the wax seal.",
		"action": "UNSEAL", "after": "Your legs feel lighter. Something elsewhere picks up its pace.",
	},
	"painting": {
		"title": "Family Painting", "text": "The back is scratched where someone tore it off its hook.",
		"after": "You are carrying the painting. Take it to the empty mount in the central hallway.",
	},
	"battery": {"title": "Spare Battery", "text": "Enough charge to extend a lit torch cycle."},
	"note": {"title": "Household Note", "text": "When the lights go out, count the steps to the bathroom. Leave the generator running."},
}

var slots: Dictionary = {}
var read_clues: Dictionary = {}

func register(id: String, title: String, room: Room) -> void:
	assert(!slots.has(id),"Duplicate container: "+id)
	slots[id] = {"title": title, "room": room, "item": "", "resolved": false}

func populate(rng: RandomNumberGenerator) -> void:
	read_clues.clear()
	for slot in slots.values():
		slot.item = ""
		slot.resolved = false
	for id in CLUES:
		_place_loot(id,CLUES[id].rooms,rng)
	for id in ["mask","painting","wine"]:
		_place_loot(id,ARTIFACT_ROOMS[id],rng)
	_place_loot("battery",BASEMENT_ROOMS,rng)
	_place_loot("battery",ATTIC_ROOMS,rng)
	_place_loot("battery",ATTIC_ROOMS,rng)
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
	return read_clues.has_all(CLUES.keys())
