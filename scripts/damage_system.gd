extends Node

signal component_detached(id: String)
signal destroyed

var components: Dictionary = {}
var debris_list: Array = []
var plane: Node3D
var speed := 0.0

var thrust_factor := 1.0
var drag_factor := 1.0
var lift_factor := 1.0
var roll_bias := 0.0
var pitch_authority := 1.0
var roll_authority := 1.0
var yaw_authority := 1.0


func setup(p: Node3D) -> void:
	plane = p


func register(id: String, node: Node3D, parent_id: String = "") -> void:
	components[id] = {
		"id": id,
		"node": node,
		"parent": parent_id,
		"integrity": 1.0,
		"attached": true,
		"children": [],
		"smoke": null,
	}
	if parent_id != "" and components.has(parent_id):
		components[parent_id]["children"].append(id)


func apply_damage(id: String, amount: float) -> void:
	if not components.has(id):
		return
	var c: Dictionary = components[id]
	if not c["attached"]:
		return
	c["integrity"] = maxf(c["integrity"] - amount, 0.0)
	_update_visual(c)
	if c["integrity"] <= 0.0:
		_detach(id)
	_recompute()
	if id == "fuselage" and c["integrity"] <= 0.0:
		destroyed.emit()


func _detach(id: String) -> void:
	var c: Dictionary = components[id]
	if not c["attached"]:
		return
	c["attached"] = false
	var node: Node3D = c["node"]
	if node != null and is_instance_valid(node):
		_spawn_debris(node)
	for child in c["children"]:
		_detach_child(child)
	component_detached.emit(id)


func _detach_child(id: String) -> void:
	var c: Dictionary = components[id]
	if not c["attached"]:
		return
	c["attached"] = false
	var node: Node3D = c["node"]
	if node != null and is_instance_valid(node):
		node.visible = false
	for child in c["children"]:
		_detach_child(child)
	component_detached.emit(id)


func _spawn_debris(node: Node3D) -> void:
	var debris := node.duplicate() as Node3D
	node.visible = false
	var scene := get_tree().current_scene
	if scene == null:
		return
	scene.add_child(debris)
	debris.global_transform = node.global_transform
	var vel := Vector3.ZERO
	if plane != null and is_instance_valid(plane):
		vel = -plane.global_basis.z * speed
	vel += Vector3(randf_range(-3.0, 3.0), randf_range(0.0, 3.0), randf_range(-3.0, 3.0))
	debris.set_meta("vel", vel)
	debris_list.append(debris)


func _process(delta: float) -> void:
	var alive: Array = []
	for d in debris_list:
		if not is_instance_valid(d):
			continue
		var vel: Vector3 = d.get_meta("vel")
		vel.y -= 9.81 * delta
		d.global_position += vel * delta
		d.rotate_object_local(Vector3.RIGHT, delta * 2.0)
		d.set_meta("vel", vel)
		if d.global_position.y > 0.0:
			alive.append(d)
		else:
			d.queue_free()
	debris_list = alive


func _update_visual(c: Dictionary) -> void:
	if c["id"] != "engine":
		return
	var node: Node3D = c["node"]
	if node == null or not is_instance_valid(node):
		return
	if c["integrity"] < 0.6 and c["smoke"] == null:
		var smoke := CPUParticles3D.new()
		smoke.amount = 24
		smoke.lifetime = 1.5
		smoke.direction = Vector3.UP
		smoke.spread = 20.0
		smoke.gravity = Vector3(0, 2.0, 0)
		smoke.initial_velocity_min = 2.0
		smoke.initial_velocity_max = 5.0
		smoke.scale_amount_min = 0.3
		smoke.scale_amount_max = 0.8
		var mesh := SphereMesh.new()
		mesh.radius = 0.3
		mesh.height = 0.6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.15, 0.15, 0.15, 0.6)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = mat
		smoke.mesh = mesh
		smoke.position = Vector3(0, 0, -2.5)
		node.add_child(smoke)
		smoke.emitting = true
		c["smoke"] = smoke
	if c["integrity"] < 0.3 and c["smoke"] != null:
		c["smoke"].color = Color(1.0, 0.4, 0.1)


func _recompute() -> void:
	thrust_factor = 1.0
	drag_factor = 1.0
	lift_factor = 1.0
	roll_bias = 0.0
	pitch_authority = 1.0
	roll_authority = 1.0
	yaw_authority = 1.0
	if components.has("engine"):
		var e: Dictionary = components["engine"]
		thrust_factor = e["integrity"] if e["attached"] else 0.0
	for side in ["L", "R"]:
		var id: String = "wing" + str(side)
		if not components.has(id):
			continue
		var w: Dictionary = components[id]
		var condition: float = w["integrity"] if w["attached"] else 0.0
		lift_factor -= (1.0 - condition) * 0.5
		if not w["attached"]:
			drag_factor += 0.35
			roll_bias += (1.0 if side == "L" else -1.0) * 0.8
		elif condition < 0.5:
			roll_bias += (1.0 if side == "L" else -1.0) * (0.5 - condition) * 0.8
	for surface in ["elevator", "rudder"]:
		if not components.has(surface):
			continue
		var s: Dictionary = components[surface]
		var f: float = s["integrity"] if s["attached"] else 0.0
		if surface == "elevator":
			pitch_authority = minf(pitch_authority, 0.25 + 0.75 * f)
		else:
			yaw_authority = minf(yaw_authority, 0.25 + 0.75 * f)
	var ail := 0.0
	var ail_count := 0
	for id in ["aileronUL", "aileronUR", "aileronLL", "aileronLR"]:
		if components.has(id):
			var a: Dictionary = components[id]
			ail += a["integrity"] if a["attached"] else 0.0
			ail_count += 1
	if ail_count > 0:
		roll_authority = 0.25 + 0.75 * (ail / ail_count)
	lift_factor = clampf(lift_factor, 0.0, 1.0)
