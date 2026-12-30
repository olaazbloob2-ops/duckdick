extends Node

var failures: Array[String] = []
var ocean


func _ready() -> void:
	ocean = load("res://scenes/OceanFlight.tscn").instantiate()
	add_child(ocean)
	await get_tree().create_timer(0.4).timeout
	_check(ocean.plane != null, "plane spawned")
	_check(ocean.ocean != null, "ocean spawned")
	_check(is_equal_approx(ocean.spec.max_speed_kph, 362.0), "BF2C-1 data loaded")
	var lofted := 0
	for mi in ocean.plane.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
			var arrays: Array = mi.mesh.surface_get_arrays(0)
			if arrays[Mesh.ARRAY_VERTEX].size() > 100:
				lofted += 1
	_check(lofted >= 5, "lofted airframe meshes present")

	var forward0: Vector3 = -ocean.plane.global_basis.z
	_touch(Vector2(400, 360), true, 0)
	await get_tree().process_frame
	_drag(Vector2(520, 360), Vector2(120, 0), 0)
	await get_tree().create_timer(0.5).timeout
	_check(ocean.cursor.length() > 0.1, "drag moves steering cursor")
	var forward1: Vector3 = -ocean.plane.global_basis.z
	_check(forward0.angle_to(forward1) > 0.05, "plane follows steering input")
	_check(ocean.plane.global_basis.x.y < -0.02, "turn right banks right wing down")
	_touch(Vector2(520, 360), false, 0)
	await get_tree().create_timer(1.2).timeout
	_check(ocean.cursor.length() < 0.15, "cursor recenters on release")

	_touch(Vector2(400, 360), true, 0)
	await get_tree().process_frame
	_drag(Vector2(400, 240), Vector2(0, -120), 0)
	await get_tree().create_timer(0.5).timeout
	var peak_pitch := -1.0
	for i in 20:
		await get_tree().create_timer(0.03).timeout
		peak_pitch = maxf(peak_pitch, (-ocean.plane.global_basis.z).y)
	_check(peak_pitch > 0.05, "pull up pitches nose up")
	_touch(Vector2(400, 240), false, 0)
	await get_tree().create_timer(1.2).timeout

	var lr: Rect2 = ocean.lever_rect
	_check(lr.size.x > 0.0, "lever rect computed")
	_touch(Vector2(lr.get_center().x, lr.end.y - 10.0), true, 1)
	await get_tree().process_frame
	_check(ocean.throttle < 0.2, "lever down = low throttle")
	_drag(Vector2(lr.get_center().x, lr.position.y + 2.0), Vector2(0, -lr.size.y), 1)
	await get_tree().create_timer(0.2).timeout
	_check(ocean.throttle > 1.0, "lever to red zone = WEP throttle")
	_check(ocean.wep_active, "WEP active above 100 percent")
	await get_tree().create_timer(1.0).timeout
	_check(ocean.engine_heat > 0.0, "WEP builds engine heat")
	_check(ocean.engine_heat < 0.05, "WEP heat builds slowly")
	_touch(Vector2(lr.get_center().x, lr.position.y + 2.0), false, 1)

	ocean.plane.global_basis = Basis.IDENTITY
	ocean.plane.global_position = Vector3(0, 300, 0)
	ocean.cursor = Vector2.ZERO
	ocean.look_yaw = 0.0
	ocean.look_pitch = 0.0

	var plane_fwd: Vector3 = -ocean.plane.global_basis.z
	ocean.apply_look_delta(Vector2(0, -2000))
	await get_tree().create_timer(0.2).timeout
	_check(ocean.look_pitch > PI, "camera pitch unclamped 360")
	_check((-ocean.plane.global_basis.z).angle_to(plane_fwd) < 0.2, "looking around does not turn plane")
	ocean.apply_look_delta(Vector2(0, 2000))

	ocean.toggle_view()
	await get_tree().create_timer(0.3).timeout
	_check(ocean.view_mode == "cockpit", "cockpit view toggled")
	_check(ocean.camera.global_position.distance_to(ocean.plane.global_position) < 3.0, "cockpit camera at aircraft")
	ocean.toggle_view()

	_check(ocean.hud.dmg_panel != null and not ocean.hud.dmg_panel.visible, "damage panel hidden by default")
	ocean.hud._on_dmg_toggle()
	_check(ocean.hud.dmg_panel.visible, "DMG button opens damage panel")
	ocean.hud._on_dmg_toggle()

	ocean.throttle = 1.0
	var s0: float = ocean.speed
	await get_tree().create_timer(0.2).timeout
	_check(ocean.speed - s0 < 5.0, "speed changes gradually")
	await get_tree().create_timer(2.0).timeout
	_check(ocean.speed > s0, "throttle increases speed")
	_check(ocean.speed < 115.0, "top speed bounded by drag")

	ocean.damage_component("wingL")
	await get_tree().create_timer(0.2).timeout
	_check(not ocean.damage.components["wingL"]["attached"], "wing detaches when destroyed")
	_check(not ocean.damage.components["aileronUL"]["attached"], "child surfaces detach with wing")
	_check(ocean.damage.lift_factor < 1.0, "wing loss reduces lift")
	_check(absf(ocean.damage.roll_bias) > 0.0, "wing loss creates roll bias")
	_check(ocean.damage.debris_list.size() > 0, "detached wing becomes debris")

	ocean.plane.global_position.y = 1.0
	await get_tree().create_timer(0.2).timeout
	_check(ocean.crashed, "ocean contact crashes plane")

	for f in failures:
		print("FAIL: ", f)
	if failures.is_empty():
		print("OCEAN CONTROLS TEST PASS")
	get_tree().quit()


func _to_window(pos: Vector2) -> Vector2:
	return ocean.get_viewport().get_final_transform() * pos


func _touch(pos: Vector2, pressed: bool, index: int) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = _to_window(pos)
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(pos: Vector2, relative: Vector2, index: int) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = _to_window(pos)
	e.relative = relative * ocean.get_viewport().get_final_transform().get_scale()
	Input.parse_input_event(e)


func _check(condition: bool, name: String) -> void:
	if condition:
		print("ok: ", name)
	else:
		failures.append(name)
