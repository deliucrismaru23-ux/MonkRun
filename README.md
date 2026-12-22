# MonkRun

Godot 4.8 starter project for a standalone VR multiplayer game.

## Current prototype
- Simple spawn area with three green mode buttons.
- Horror test scene with a basic player target.
- Mimic prototype: copied-player placeholder disguise, fixed true form, accusation-triggered reveal, two remains left in the scene, and a 60-second solo reveal timer when `solo_mode` metadata is enabled.
- Owner pen prototype: drawing component and local autograph JSON save.

## Important limitations
This is not yet a complete VR or multiplayer implementation. The current horror scene uses a test marker, not a networked player avatar. The Mimic does not yet clone real player avatars or voices, read movement histories, infiltrate real networked groups, or detect spoken accusations. Those need the player rig, voice/privacy consent, and multiplayer systems first.

The pen script is a prototype. It needs to be attached to a verified owner's VR hand socket and connected to tracked pen-tip positions. Autographs currently save to `user://autographs.json` on that device only. Permanent cross-device collections require authenticated server storage and server-side signature verification; that is not implemented yet.

## Open in Godot
Import this folder in Godot 4.8. Main scene: `scenes/Main.tscn`.
