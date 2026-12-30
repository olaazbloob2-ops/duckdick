extends Node3D

var velocity := Vector3.ZERO
var damage := 10.0
var team := "player"
var lifetime := 2.5


func _ready() -> void:
	add_to_group("bullets")
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, 1.8)
	var mat := StandardMaterial3D.new()
	if team == "player":
		mat.albedo_color = Color(1.0, 0.9, 0.4)
		mat.emission = Color(1.0, 0.8, 0.3)
	else:
		mat.albedo_color = Color(1.0, 0.4, 0.3)
		mat.emission = Color(1.0, 0.25, 0.1)
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 2.0
	mi.material_override = mat
	mi.mesh = box
	add_child(mi)


func setup(dir: Vector3, speed: float) -> void:
	velocity = dir.normalized() * speed
	var up := Vector3.UP
	if absf(dir.dot(Vector3.UP)) > 0.99:
		up = Vector3.FORWARD
	look_at(global_position + dir, up)


func _process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	global_position += velocity * delta
	if global_position.y < 0.0:
		queue_free()
		return
	var group_name := "enemies" if team == "player" else "player"
	for t in get_tree().get_nodes_in_group(group_name):
		if not is_instance_valid(t):
			continue
		if t.global_position.distance_to(global_position) < 2.5:
			if t.has_method("take_damage"):
				t.take_damage(damage)
			queue_free()
			return
