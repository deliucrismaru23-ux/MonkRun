extends CharacterBody3D

## Monster gameplay controller with no built-in visual model.
## Add the project owner's monster scene as a child of this CharacterBody3D.

@export var move_speed: float = 2.8
@export var detection_range: float = 11.0
@export var lose_range: float = 16.0

var target: Node3D
var chasing := false
var patrol_direction := 1.0
var patrol_timer := 0.0


func _ready() -> void:
	add_to_group("horror_monster")
	_ensure_collision_shape()


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D

	if target != null:
		var distance := global_position.distance_to(target.global_position)
		if distance <= detection_range:
			chasing = true
		elif distance >= lose_range:
			chasing = false

	if chasing and target != null:
		var direction := target.global_position - global_position
		direction.y = 0.0
		if direction.length() > 0.1:
			direction = direction.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	else:
		patrol_timer += delta
		if patrol_timer >= 2.5:
			patrol_timer = 0.0
			patrol_direction *= -1.0
		velocity.x = patrol_direction * move_speed * 0.35
		velocity.z = 0.0

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func _ensure_collision_shape() -> void:
	if get_node_or_null("CollisionShape3D") != null:
		return
	var collider := CollisionShape3D.new()
	collider.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 2.5
	collider.shape = shape
	collider.position.y = 1.25
	add_child(collider)
