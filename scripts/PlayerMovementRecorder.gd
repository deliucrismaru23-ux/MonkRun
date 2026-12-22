extends Node
class_name MonkRunPlayerMovementRecorder

## Records coarse movement samples for gameplay AI.
## It stores positions/rotations only, not microphone audio or personal data.

@export var tracked_node: Node3D
@export_range(0.05, 2.0, 0.05) var sample_interval := 0.25
@export_range(5, 120, 1) var max_samples := 40

var samples: Array[Dictionary] = []
var _time_until_sample := 0.0

signal sample_recorded(sample: Dictionary)

func _ready() -> void:
	if tracked_node == null:
		tracked_node = get_parent() as Node3D

func _process(delta: float) -> void:
	_time_until_sample -= delta
	if _time_until_sample > 0.0:
		return
	_time_until_sample = sample_interval
	record_sample()

func record_sample() -> void:
	if not is_instance_valid(tracked_node):
		return
	var sample := {
		"time": Time.get_ticks_msec(),
		"position": tracked_node.global_position,
		"rotation": tracked_node.global_rotation
	}
	samples.append(sample)
	while samples.size() > max_samples:
		samples.pop_front()
	sample_recorded.emit(sample)

func get_recent_samples(count: int = 10) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var start_index := maxi(0, samples.size() - maxi(0, count))
	for index in range(start_index, samples.size()):
		result.append(samples[index].duplicate(true))
	return result

func get_average_speed() -> float:
	if samples.size() < 2:
		return 0.0
	var first: Dictionary = samples[0]
	var last: Dictionary = samples[samples.size() - 1]
	var elapsed := float(last["time"] - first["time"]) / 1000.0
	if elapsed <= 0.0:
		return 0.0
	return (last["position"] as Vector3).distance_to(first["position"] as Vector3) / elapsed

func clear_history() -> void:
	samples.clear()
