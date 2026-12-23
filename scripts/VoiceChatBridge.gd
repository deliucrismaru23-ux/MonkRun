extends Node
class_name MonkRunVoiceChatBridge

## Integration boundary for a future consent-based voice provider.
## This script deliberately does not capture, store, transform, or transmit microphone audio.
signal voice_chat_enabled_changed(enabled: bool)
signal voice_packet_provider_requested(peer_id: int, packet: PackedByteArray)
signal voice_provider_status_changed(connected: bool, message: String)

var voice_chat_enabled := false
var microphone_consent := false
var voice_mimic_consent := false
var provider_connected := false

func set_microphone_consent(consented: bool) -> void:
	microphone_consent = consented
	if not consented:
		voice_mimic_consent = false
		set_voice_chat_enabled(false)

## Voice imitation is a separate, optional opt-in. It never follows automatically
## from accepting the general Terms and Conditions.
func set_voice_mimic_consent(consented: bool) -> void:
	voice_mimic_consent = consented and microphone_consent

func may_use_voice_for_mimic() -> bool:
	return microphone_consent and voice_mimic_consent and voice_chat_enabled and provider_connected

func set_voice_chat_enabled(enabled: bool) -> bool:
	if enabled and not microphone_consent:
		voice_provider_status_changed.emit(false, "Microphone permission and consent are required.")
		return false
	voice_chat_enabled = enabled
	voice_chat_enabled_changed.emit(enabled)
	return true

## Called by a separately implemented, approved voice provider.
func receive_provider_status(connected: bool, message: String = "") -> void:
	provider_connected = connected
	voice_provider_status_changed.emit(connected, message)

## Placeholder for provider integration; never called with raw microphone data here.
func submit_provider_packet(peer_id: int, packet: PackedByteArray) -> void:
	if not voice_chat_enabled or not provider_connected or peer_id <= 0 or packet.is_empty():
		return
	voice_packet_provider_requested.emit(peer_id, packet)
