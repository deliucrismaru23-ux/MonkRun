extends Node3D
class_name MonkRunStaffBranch

## Attach this to the staff branch scene. Assign the owner's/moderator's existing
## model roots; this script never creates or edits character meshes.
signal transformation_changed(role: String, enabled: bool)
signal branch_denied

@export var staff_authority: MonkRunStaffAuthorityManager
@export var owner_look: Node3D
@export var moderator_look: Node3D
@export var normal_look: Node3D

var branch_active := false

func _ready() -> void:
	if owner_look != null:
		owner_look.visible = false
	if moderator_look != null:
		moderator_look.visible = false

func set_branch_active(enabled: bool) -> void:
	if not is_multiplayer_authority():
		return
	var peer_id := multiplayer.get_unique_id()
	var role := staff_authority.get_role(peer_id) if staff_authority != null else "none"
	if enabled and role not in ["owner", "moderator"]:
		branch_denied.emit()
		return
	branch_active = enabled
	_apply_transformation(role if enabled else "none", enabled)

func _apply_transformation(role: String, enabled: bool) -> void:
	if normal_look != null:
		normal_look.visible = not enabled
	if owner_look != null:
		owner_look.visible = enabled and role == "owner"
	if moderator_look != null:
		moderator_look.visible = enabled and role == "moderator"
	transformation_changed.emit(role, enabled)
