extends Node
class_name AnonymousVoice

signal voice_profile_selected(profile: Dictionary)
signal anonymous_voice_enabled_changed(enabled: bool)

# Random disguise profile is selected once per anonymous session.
# These are profile settings; microphone capture and network voice routing
# must be connected by the multiplayer voice-chat layer.
const VOICE_PROFILES: Array[Dictionary] = [
	{"id": "deep", "label": "Deep", "pitch_scale": 0.82, "filter": "low"},
	{"id": "bright", "label": "Bright", "pitch_scale": 1.16, "filter": "none"},
	{"id": "radio", "label": "Radio", "pitch_scale": 0.96, "filter": "radio"},
	{"id": "hollow", "label": "Hollow", "pitch_scale": 0.90, "filter": "hollow"},
	{"id": "rough", "label": "Rough", "pitch_scale": 1.04, "filter": "rough"},
	{"id": "soft", "label": "Soft", "pitch_scale": 1.08, "filter": "soft"}
]

var anonymous_enabled := false
var current_profile: Dictionary = {}

func set_anonymous_enabled(enabled: bool) -> void:
	if enabled == anonymous_enabled:
		return
	anonymous_enabled = enabled
	if anonymous_enabled:
		var options := VOICE_PROFILES.duplicate(true)
		options.shuffle()
		current_profile = options[0]
		voice_profile_selected.emit(current_profile)
	else:
		current_profile = {}
	voice_profile_selected.emit(current_profile)
	anonymous_voice_enabled_changed.emit(anonymous_enabled)

func get_current_profile() -> Dictionary:
	return current_profile.duplicate(true)
