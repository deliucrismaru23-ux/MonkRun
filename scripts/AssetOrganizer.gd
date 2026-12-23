@tool
extends EditorScript

## MonkRun asset organiser for Godot 4.x.
## Run this from the Godot Script editor.
## First run is preview-only. Review the Output panel before enabling moves.

const PREVIEW_ONLY: bool = true
const ROOT: String = "res://"

const DESTINATIONS := {
	"player": "res://models/player",
	"monsters": "res://models/monsters",
	"cosmetics": "res://models/cosmetics",
	"items": "res://models/items",
	"lobby": "res://models/lobby",
	"environment": "res://models/environment",
	"animations": "res://models/animations",
}

const SCAN_EXTENSIONS := [
	"glb", "gltf", "obj", "fbx", "dae", "blend",
	"png", "jpg", "jpeg", "webp", "tga", "bmp",
	"wav", "ogg", "mp3", "tres", "res"
]

func _run() -> void:
	print("\n========== MONKRUN ASSET ORGANISER ==========")
	print("Mode: ", "PREVIEW ONLY" if PREVIEW_ONLY else "MOVE FILES")

	for folder in DESTINATIONS.values():
		var absolute_dir := ProjectSettings.globalize_path(folder)
		var err := DirAccess.make_dir_recursive_absolute(absolute_dir)
		if err != OK and err != ERR_ALREADY_EXISTS:
			push_warning("Could not create folder: %s (error %s)" % [folder, err])

	var files := DirAccess.get_files_at(ROOT)
	files.sort()
	var planned := 0
	var skipped := 0
	var failed := 0

	for file_name in files:
		var extension := file_name.get_extension().to_lower()
		if extension not in SCAN_EXTENSIONS:
			continue

		var category := _category_for(file_name)
		if category == "":
			print("SKIP (unrecognised name): ", file_name)
			skipped += 1
			continue

		var destination_dir: String = DESTINATIONS[category]
		var source_path := ROOT.path_join(file_name)
		var destination_path := destination_dir.path_join(file_name)

		if FileAccess.file_exists(destination_path) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(destination_path)):
			print("SKIP (destination already exists): ", destination_path)
			skipped += 1
			continue

		if PREVIEW_ONLY:
			print("[PREVIEW] %s -> %s" % [source_path, destination_path])
			planned += 1
		else:
			var move_error := DirAccess.rename_absolute(
				ProjectSettings.globalize_path(source_path),
				ProjectSettings.globalize_path(destination_path)
			)
			if move_error == OK:
				print("[MOVED] %s -> %s" % [source_path, destination_path])
				planned += 1
			else:
				push_warning("Move failed for %s (error %s)" % [file_name, move_error])
				failed += 1

	print("--------------------------------------------")
	if PREVIEW_ONLY:
		print("Preview complete: %d file(s) would move; %d skipped." % [planned, skipped])
		print("If the destinations look right, set PREVIEW_ONLY = false and run again.")
	else:
		print("Complete: %d moved; %d skipped; %d failed." % [planned, skipped, failed])
		EditorInterface.get_resource_filesystem().scan()
	print("============================================\n")


func _category_for(file_name: String) -> String:
	var n := file_name.to_lower()

	# Check specific names before broad categories.
	if "monkrunplayer" in n or "player_model" in n or n.begins_with("player"):
		return "player"
	if "hueco" in n or "mimic" in n or "monster" in n:
		return "monsters"
	if "pen1" in n or "owner_pen" in n or "cosmetic" in n:
		return "cosmetics"
	if "stick_9" in n or "stick9" in n or "branch" in n or "owner_moderator" in n:
		return "items"
	if "computer" in n or "keyboard" in n or "laptop" in n:
		return "lobby"
	if "animation" in n or "anim_" in n:
		return "animations"
	if "environment" in n or "map" in n or "lobby_room" in n:
		return "environment"

	return ""
