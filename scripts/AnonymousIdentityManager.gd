extends Node
class_name MonkRunAnonymousIdentityManager

## Cosmetic anonymity only. The authenticated server identity must never change.
## Do not use this as an authentication or anti-ban system.
signal anonymous_identity_changed(enabled: bool, display_name: String, colour_code: String)
signal voice_profile_requested(profile_id: String)

@export var player_data: MonkRunPlayerData
@export var anonymous_voice: AnonymousVoice

var enabled := false
var original_profile: Dictionary = {}
var anonymous_profile: Dictionary = {}

const NAME_POOL := ["QuietMoth", "BluePebble", "LostComet", "SoftEcho", "GreyFox", "TinyOrbit"]

func _ready() -> void:
	if player_data == null:
		player_data = get_node_or_null("../PlayerData") as MonkRunPlayerData

func set_anonymous_enabled(value: bool) -> void:
	if enabled == value:
		return
	if player_data == null:
		push_warning("AnonymousIdentityManager needs PlayerData.")
		return
	enabled = value
	if enabled:
		original_profile = player_data.get_profile()
		anonymous_profile = _make_random_profile()
		player_data.set_display_name(str(anonymous_profile["display_name"]))
		player_data.set_colour_code(str(anonymous_profile["colour_code"]))
		if anonymous_voice != null:
			anonymous_voice.set_anonymous_enabled(true)
	else:
		player_data.set_display_name(str(original_profile.get("display_name", "Player")))
		player_data.set_colour_code(str(original_profile.get("colour_code", "5-5-5")))
		if anonymous_voice != null:
			anonymous_voice.set_anonymous_enabled(false)
		anonymous_profile.clear()
	anonymous_identity_changed.emit(enabled, str(player_data.profile.get("display_name", "")), str(player_data.profile.get("colour_code", "")))

func _make_random_profile() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var random_name: String = str(NAME_POOL[rng.randi_range(0, NAME_POOL.size() - 1)])
	var code: String = "%d-%d-%d" % [rng.randi_range(0, 9), rng.randi_range(0, 9), rng.randi_range(0, 9)]
	return {"display_name": random_name, "colour_code": code}
