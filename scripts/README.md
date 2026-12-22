# MonkRun script map

Godot version: 4.8  
Language: GDScript  
Target: standalone Meta Quest 2

## Model ownership boundary

Player and monster models are authored by the project owner. Gameplay scripts must reference exported Node3D/NodePath interfaces and must not generate, replace, resize, or redesign those models.

## Existing core scripts

- `GameManager.gd` — local game mode and round state.
- `PlayerData.gd` — local player profile and cosmetic selections.
- `PlayerRegistry.gd` — scene player registration.
- `SpawnManager.gd` — instantiates the assigned player scene at assigned spawn markers.
- `ArmLocomotion.gd` — tracked-hand physics locomotion; requires XR hand anchors and contact areas to be assigned.
- `NetworkManager.gd` — ENet transport for local/LAN testing, up to 20 players.
- `LobbyCodeManager.gd` — player-facing lobby code flow.
- `MatchmakingDirectoryBridge.gd` — signal boundary for a hosted lobby directory.
- `ModeRoundController.gd` — local Monster and Infection Tag round logic.
- `RoundTimer.gd` — reusable round countdown.
- `HorrorObjectiveManager.gd` — objective state and progress.
- `PuzzleInteractable.gd` — interaction endpoint for custom puzzle scenes.
- `Mimic.gd` — current prototype Mimic movement and reveal logic. Its placeholder visual methods are not final; replace the model hookup only when the owner's model is ready.
- `MimicBehaviourController.gd` — separate behaviour-state interface for copied identity, glitches and hunt targeting.
- `MimicSuspicionManager.gd` — player-triggered suspicion and accusation logic; no always-on voice listening.
- `PlayerMovementRecorder.gd` — short in-memory movement samples for AI behaviour.
- `StaffMenu.gd` — moderator/owner UI presentation.
- `StaffAuthorityManager.gd` — permission gate interface; roles must come from a trusted backend.
- `AnonymousIdentityManager.gd` — temporary display identity and voice-profile selection hook; server identity remains unchanged.
- `AnonymousVoice.gd` — voice profile metadata only.
- `VoiceChatBridge.gd` — consent/provider integration boundary; does not capture or transmit microphone audio.
- `OwnerPen.gd` — tracked pen-tip drawing prototype and local autograph save.
- `SaveManager.gd` — local JSON save slots.
- `SettingsManager.gd` — local comfort, audio, subtitles and haptics preferences.
- `CosmeticManager.gd` — cosmetic unlock/equip logic.
- `AchievementManager.gd` — local achievement progress.
- `ReportManager.gd` — report validation and backend handoff signal.
- `PlayerSessionState.gd` — runtime-only connected-player state.
- `Monster.gd` — basic monster chase/patrol prototype. Use the owner's monster model separately.
- `Horror.gd` — current horror test scene controller.
- `Main.gd` — current starting/preview scene.

## Integration order

1. Assign the owner's player scene to `SpawnManager.player_scene`; assign spawn markers.
2. Assign tracked XR hand nodes and hand-contact Area3D nodes to `ArmLocomotion`.
3. Register spawned/networked player roots with `PlayerRegistry`; keep each player in group `player`.
4. Add `NetworkManager`, `LobbyCodeManager`, and `MatchmakingDirectoryBridge` to the session/laptop scene. Connect directory signals to a real service before expecting public lobby codes to work.
5. Connect `ModeRoundController` to the authoritative session player list. Do not let a client decide online roles or winners.
6. Connect horror puzzle interactions to `HorrorObjectiveManager`; connect objective completion to the round flow.
7. Attach the Mimic behaviour/suspicion controllers to the horror systems and route their signals to the owner's Mimic model. Do not let the behaviour controller create meshes.
8. Obtain staff roles from a trusted account service, then call `StaffAuthorityManager.apply_verified_role`. Validate every staff action again on the server.
9. Connect `VoiceChatBridge` only to a consent-based voice provider after microphone permission and privacy disclosures are implemented.
10. Connect profile, settings, cosmetics and achievements to the relevant laptop/UI panels.

## External systems still required

These are intentionally not faked by local scripts:

- Public matchmaking directory, code collision handling, expiry, server discovery, NAT traversal/relay and dedicated hosting.
- Authenticated accounts and trusted server-side staff role verification.
- Server-authoritative bans, moderation logs, anti-cheat, round results and progression grants.
- Cross-device/cloud saves and permanent signature records.
- Consent-based real-time voice capture, processing, moderation and transport.
- Meta platform authentication, entitlement checks, platform compliance and release integration.

## Testing rule

A script being committed does not mean Godot has parsed or runtime-tested it. Import/sync the repository, open the project in Godot 4.8, check the Output panel, then test one system at a time. Fix all reported errors before wiring in the next dependent system.
