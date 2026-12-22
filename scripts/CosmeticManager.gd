extends Node
class_name MonkRunCosmeticManager

## Cosmetic IDs are data keys. This script never creates or edits model meshes.
signal cosmetic_unlocked(cosmetic_id: String)
signal cosmetic_equipped(slot: String, cosmetic_id: String)
signal cosmetic_rejected(reason: String)

@export var player_data: MonkRunPlayerData

const COSMETIC_CATALOG := {
	"starter_hat": {"slot": "head", "default_unlocked": true},
	"red_scarf": {"slot": "neck", "default_unlocked": false},
	"blue_badge": {"slot": "chest", "default_unlocked": false},
	"owner_gun": {"slot": "handheld", "default_unlocked": true}
}

func _ready() -> void:
	if player_data == null:
		player_data = get_node_or_null("/root/PlayerData") as MonkRunPlayerData
	if player_data != null:
		_ensure_default_unlocks()

func unlock_cosmetic(cosmetic_id: String) -> bool:
	if player_data == null:
		cosmetic_rejected.emit("Player data is not connected.")
		return false
	if not COSMETIC_CATALOG.has(cosmetic_id):
		cosmetic_rejected.emit("Unknown cosmetic.")
		return false
	var success := player_data.unlock_cosmetic(cosmetic_id)
	if success:
		cosmetic_unlocked.emit(cosmetic_id)
	return success

func equip_cosmetic(cosmetic_id: String) -> bool:
	if player_data == null:
		cosmetic_rejected.emit("Player data is not connected.")
		return false
	if not COSMETIC_CATALOG.has(cosmetic_id):
		cosmetic_rejected.emit("Unknown cosmetic.")
		return false
	var slot: String = COSMETIC_CATALOG[cosmetic_id]["slot"]
	if not player_data.equip_cosmetic(slot, cosmetic_id):
		cosmetic_rejected.emit("Cosmetic is not unlocked.")
		return false
	cosmetic_equipped.emit(slot, cosmetic_id)
	return true

func clear_slot(slot: String) -> bool:
	if player_data == null:
		return false
	return player_data.equip_cosmetic(slot, "")

func get_unlocked_cosmetics() -> Array:
	if player_data == null:
		return []
	return player_data.get_profile().get("unlocked_cosmetics", []).duplicate()

func get_equipped_cosmetics() -> Dictionary:
	if player_data == null:
		return {}
	return player_data.get_profile().get("equipped_cosmetics", {}).duplicate(true)

func get_cosmetic_catalog() -> Dictionary:
	return COSMETIC_CATALOG.duplicate(true)

func _ensure_default_unlocks() -> void:
	for cosmetic_id in COSMETIC_CATALOG:
		if bool(COSMETIC_CATALOG[cosmetic_id].get("default_unlocked", false)):
			player_data.unlock_cosmetic(cosmetic_id)
