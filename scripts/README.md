# MonkRun script map

Godot version: 4.8  
Language: GDScript  
Target: standalone Meta Quest 2

## Model ownership boundary

All player, monster, cosmetic, prop and environment models are authored and supplied by the project owner. The repository intentionally contains no model meshes or placeholder 3D geometry. Gameplay scripts expose Node3D attachment points and must not generate, replace, resize or redesign visual assets.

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
- `Mimic.gd` — model-free Mimic movement and reveal logic; assign owner-created disguise and true-form roots.
- `MimicBehaviourController.gd` — behaviour-state interface for copied identity, glitches and hunt targeting.
- `MimicSuspicionManager.gd` — player-triggered suspicion and accusation logic; no always-on voice listening.
- `PlayerMovementRecorder.gd` — short in-memory movement samples for AI behaviour.
- `StaffMenu.gd` — moderator/owner UI presentation.
- `StaffAuthorityManager.gd` — server-only role assignment and replicated verified roles; a trusted account backend must call it after identity verification.
- `StaffBranch.gd` — staff-only branch activation and owner/moderator appearance switching using the owner's existing model roots.
- `OwnerGun.gd` — shared gun cosmetic with server-side owner-only hit validation, player damage hook and self-explosion hook.
- `GhostModeratorMode.gd` — moderator/owner spectator state, hiding the staff avatar from other clients and showing a translucent local ghost.
- `StaffReportBoard.gd` — recent report board UI with select, join, claim and resolve actions.
- `StaffReportService.gd` — server-authoritative live report queue for the current server session (not yet persistent across server restarts).
- `StaffRoom.gd` / `scenes/StaffRoom.tscn` — staff-only report room overlay opened from the staff menu.
- `StaffSystems.gd` — shared autoload for staff authority, player registry and report service.
- `PlayerCombat.gd` — server-authoritative health, owner-gun death and respawn endpoint.
- `AnonymousIdentityManager.gd` — temporary display identity and voice-profile selection hook; server identity remains unchanged.
- `AnonymousVoice.gd` — voice profile metadata only.
- `VoiceChatBridge.gd` — consent/provider integration boundary; does not capture or transmit microphone audio.
- `OwnerPen.gd` — tracked pen-tip drawing prototype and local autograph save.
- `SaveManager.gd` — local JSON save slots.
- `SettingsManager.gd` — local comfort, audio, subtitles and haptics preferences.
- `CosmeticManager.gd` — cosmetic unlock/equip logic; `owner_gun` is in the shared catalog and default-unlocked for everyone.
- `AchievementManager.gd` — local achievement progress.
- `ReportManager.gd` — report validation and backend handoff signal.
- `PlayerSessionState.gd` — runtime-only connected-player state.
- `Monster.gd` — model-free monster chase/patrol controller; attach the owner's monster model separately.
- `Horror.gd` — horror test scene controller.
- `Main.gd` — empty visual starting scene with camera, environment and lighting only.
- `ModelAnimationController.gd` — animation playback interface for owner-authored rigs and AnimationPlayers.
- `CosmeticMotion.gd` — optional procedural motion for owner-authored cosmetic nodes.

## Integration order

1. Assign the owner's player scene to `SpawnManager.player_scene`; assign spawn markers.
2. Assign tracked XR hand nodes and hand-contact Area3D nodes to `ArmLocomotion`.
3. Register spawned/networked player roots with `PlayerRegistry`; keep each player in group `player`.
4. Add `NetworkManager`, `LobbyCodeManager`, and `MatchmakingDirectoryBridge` to the session/laptop scene. Connect directory signals to a real service before expecting public lobby codes to work.
5. Connect `ModeRoundController` to the authoritative session player list. Do not let a client decide online roles or winners.
6. Connect horror puzzle interactions to `HorrorObjectiveManager`; connect objective completion to the round flow.
7. Assign the owner's Mimic disguise and true-form Node3D roots to `Mimic.gd`; the script contains no visual placeholders.
8. `MonkRunStaffSystems` is registered as an autoload and provides shared authority, player registry and report-service nodes. Obtain staff roles from a trusted account service on the server, then call `StaffAuthorityManager.apply_verified_role`; never call it from a client.
9. Add `StaffBranch.gd` to the branch scene and assign the existing normal/owner/moderator model roots. Only verified owner/moderator roles can activate it.
10. Add `OwnerGun.gd` to the gun cosmetic, assign the authoritative muzzle and player registry, and implement `server_apply_damage` and `server_force_self_explosion` on the player health/death controller.
11. Add `GhostModeratorMode.gd` to the staff spectator controller, assign the avatar root and collision nodes, and ensure network player roots are in group `network_players`.
12. The Staff menu opens `scenes/StaffRoom.tscn`; connect the staff-room entrance/physical room to `StaffRoom.open_staff_room()`. Reports enter the server queue through `ReportManager` and `StaffReportService`.
13. Add `PlayerCombat.gd` as a child of each networked player root, assign its `player_root` and respawn marker, and connect `explosion_requested` to your explosion VFX/audio and `player_died` to round state.
14. Connect `VoiceChatBridge` only to a consent-based voice provider after microphone permission and privacy disclosures are implemented.
15. Connect profile, settings, cosmetics and achievements to the relevant laptop/UI panels.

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


## Floating role name tags

- `PlayerNameTag.gd` creates a billboard Label3D above the player for verified Content Creators, Moderators and the Owner.
- `SpawnManager.gd` attaches the tag to spawned player roots automatically.
- The server's trusted account verification must call `StaffAuthorityManager.apply_verified_role(peer_id, "content_creator" | "moderator" | "owner")`. Never accept a role supplied by the client.
- Set each spawned player's `display_name` metadata (or call its `RoleNameTag.set_display_name(name)`) when the server profile/name sync arrives. The tag is hidden for players without one of the three verified roles.
- The label is text-only; it does not create or alter any player model.


## Lobby computer and player colour

- `LobbyController.gd` creates the local player spawn point, model attachment points for the computer and keyboard, and the colour customisation interface.
- `LobbyComputer.gd` provides the computer UI and validates RGB-style codes in the existing MonkRun `R-G-B` format (each channel 0–9).
- The colour is applied to the player scene's mesh materials and saved locally in `user://monkrun_lobby_profile.json`.
- `Main.gd` automatically looks for `res://models/player/MonkRunPlayer.glb`; alternatively assign a complete player scene in the Main scene Inspector.
- Assign the owner's computer and keyboard PackedScenes to the exported fields on Main. The scripts intentionally do not generate or replace their 3D models.
- The colour change emits `player_colour_changed(code, colour)` for the network layer to replicate. Multiplayer colour replication and VR hand/ray interaction with the computer still need to be connected and tested; the current UI is a functional local prototype.
- The model file must actually exist in the repository at `models/player/MonkRunPlayer.glb` (or be assigned manually). The current GitHub main branch did not return that file when checked.


## Creator camera (local-only)

- `CreatorCamera.gd` renders a third-person camera into a private SubViewport picture-in-picture preview on the local player's client.
- Attach it under the local player rig, assign `follow_target` to the player's camera-follow target, and optionally assign the owner's camera prop PackedScene to `camera_prop_scene`.
- Set `owner_peer_id` to the owning peer ID when this node is present in a replicated scene. Other peers free the camera node immediately; do not spawn this node as a shared network object.
- Connect local controller input to `rotate_camera(yaw_delta, pitch_delta)`, `set_zoom_distance(distance)`, `set_follow_enabled(enabled)` and `set_preview_visible(enabled)`. The methods are exposed; VR input mapping still needs to be wired to the project's XR controller actions.
- The picture-in-picture preview is local UI only. It does not record video or create a stream/recording file. Native Quest capture/recording needs a separate platform integration.

## Loading screen and logo slot

- `LoadingScreen.gd` creates a loading overlay with a logo texture slot, optional background texture, progress bar, status text and rotating MonkRun gameplay tips.
- Add it to the loading scene or instantiate it before asynchronous scene/resource loading. Assign the owner's logo and background textures in the Inspector, call `set_progress(percent, status)` as loading advances, and call `finish_loading()` when the destination scene is ready.
- If no logo is assigned, it displays the text title MONKRUN. If no background is assigned, it uses a dark fallback background.
- The script does not create the final logo artwork or background illustration; those remain owner-supplied assets.


## XR player rig and tracked avatar pose

- `XRPlayerRig.gd` is the CharacterBody3D controller for the local Quest player. Use it on a CharacterBody3D wrapper scene; do not attach it directly to a plain imported GLB root unless that root inherits CharacterBody3D.
- The wrapper scene must contain an `XROrigin3D`, an `XRCamera3D`, and left/right `XRController3D` nodes. Assign those references in the Inspector.
- Add the imported player GLB as the visual child of the wrapper. Assign `model_root` and the model's head, left-hand and right-hand pose targets. Pose targets should be `BoneAttachment3D` nodes attached to the corresponding bones in the model's Skeleton3D, or another rig-specific IK target setup.
- Add left/right hand-contact `Area3D` nodes following the tracked controllers. Their collision masks should detect world geometry only. The player wrapper needs a collision shape and must collide with the world.
- The controller moves the CharacterBody3D using tracked-hand pushes and updates the assigned head/hand pose targets. It sends root/head/hand transforms to other peers with an unreliable authority RPC when multiplayer is active. Player scene authority must be assigned to the owning peer by the spawn/network layer.
- `XRPlayerRig.gd` does not guess bone names or build a skeleton/IK rig. Those assignments depend on the exact player model skeleton and must be wired after inspecting the imported rig.
- OpenXR must be enabled and configured in the Godot project and Android export settings; the script alone does not initialise Quest tracking.

## Mimic monster model asset status

- `Mimic.gd` exposes `disguise_root` and `true_form_root` Node3D slots for the owner's imported Mimic appearance. Add the imported model scene under the matching visual root and assign the roots in the Mimic scene Inspector.
- The uploaded `PBR-Hueco.zip` contains only PBR texture maps (BaseColor, Height, Metallic, Normal and Roughness); it does not contain a GLB, GLTF, BLEND or other mesh/model file. These textures can be used to build a material for the Mimic once its mesh is supplied, but they cannot create the monster geometry by themselves.


## Voice consent and Mimic voice feature

- `VoiceChatBridge.gd` requires microphone consent before voice chat can be enabled.
- Mimic voice imitation has an additional separate opt-in: call `set_voice_mimic_consent(true)` only after the player actively accepts the dedicated in-game choice. Accepting the general Terms or enabling ordinary voice chat is not enough.
- Use `may_use_voice_for_mimic()` as the final gate before sending audio to a Mimic voice-processing provider. It returns false unless microphone consent, separate Mimic consent, voice chat and provider connection are all active.
- Revoking microphone consent disables voice chat and clears Mimic voice consent. The player must opt in again if they later want the feature.
- See `TERMS_AND_CONDITIONS.md` for the intended player-facing disclosure. The live voice capture, voice-processing provider, secure transport, retention controls and moderation are not implemented by this bridge.
- `PEN1.glb` is the owner pen cosmetic supplied by the project owner. Import it at `res://models/cosmetics/owner_pen.glb` and assign it to the Owner Pen cosmetic scene; the current script handles pen interaction logic, not the model import.
