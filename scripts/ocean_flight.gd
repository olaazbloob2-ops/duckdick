extends Node3D

const BF2CModel = preload("res://scripts/bf2c_model.gd")
const OceanHud = preload("res://scripts/ocean_hud.gd")
const PlaneFactory = preload("res://scripts/plane_factory.gd")
const FlightModel = preload("res://scripts/flight_model.gd")
const DamageSystem = preload("res://scripts/damage_system.gd")

const STEER_SENSITIVITY := 1.6
const MAX_STEER_ANGLE := 0.55
const TURN_RATE := 2.4
const ROLL_RATE := 1.6
const CURSOR_RECENTRAL_SPEED := 4.0
const LOOK_SENSITIVITY := 0.005
const WEP_MAX := 1.1
const OCEAN_SIZE := 8000.0

var spec
var plane: Node3D
var camera: Camera3D
var ocean: MeshInstance3D
var ocean_mat: ShaderMaterial
var shadow: MeshInstance3D
var hud
var flight
var damage

var throttle := 0.75
var engine_throttle := 0.75
var speed := 60.0
var cursor := Vector2.ZERO
var engine_heat := 0.0
var overheated := false
var crashed := false
var wep_active := false

var steer_index := -1
var lever_index := -1
var look_index := -1
var look_yaw := 0.0
var look_pitch := 0.0
var mouse_look := false
var view_mode := "chase"
var lever_rect := Rect2()


func _ready() -> void:
	spec = load("res://data/bf2c1.tres")
	flight = FlightModel.new()
	flight.speed = 60.0
	_build_world()
	_build_plane()
	_build_camera()
	_build_ocean()
	_build_shadow()
	_update_lever_rect()
	hud = OceanHud.new()
	add_child(hud)
	hud.setup(self)


func _process(delta: float) -> void:
	_update_lever_rect()
	if crashed:
		if Input.is_physical_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return
	_update_engine(delta)
	_update_flight(delta)
	_update_camera(delta)
	ocean.global_position = Vector3(plane.global_position.x, 0.0, plane.global_position.z)
	_update_shadow()
	damage.speed = speed


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if lever_rect.has_point(event.position) and lever_index == -1:
				lever_index = event.index
				_throttle_from_y(event.position.y)
			elif steer_index == -1:
				steer_index = event.index
			elif look_index == -1:
				look_index = event.index
		else:
			if event.index == lever_index:
				lever_index = -1
			elif event.index == steer_index:
				steer_index = -1
			elif event.index == look_index:
				look_index = -1
	elif event is InputEventScreenDrag:
		if event.index == lever_index:
			_throttle_from_y(event.position.y)
		elif event.index == steer_index:
			var vp := get_viewport().get_visible_rect().size
			cursor += event.relative * STEER_SENSITIVITY * 2.0 / vp
			if cursor.length() > 1.0:
				cursor = cursor.normalized()
		elif event.index == look_index:
			apply_look_delta(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		mouse_look = event.pressed
	elif event is InputEventMouseMotion and mouse_look:
		apply_look_delta(event.relative)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				damage.apply_damage("wingL", 1.0)
			KEY_2:
				damage.apply_damage("wingR", 1.0)
			KEY_3:
				damage.apply_damage("engine", 0.5)
			KEY_4:
				damage.apply_damage("elevator", 1.0)
			KEY_5:
				damage.apply_damage("rudder", 1.0)
			KEY_6:
				damage.apply_damage("fuselage", 1.0)


func apply_look_delta(rel: Vector2) -> void:
	look_yaw -= rel.x * LOOK_SENSITIVITY
	look_pitch -= rel.y * LOOK_SENSITIVITY


func toggle_view() -> void:
	view_mode = "cockpit" if view_mode == "chase" else "chase"


func _throttle_from_y(y: float) -> void:
	throttle = clampf((lever_rect.end.y - y) / lever_rect.size.y, 0.0, 1.0) * WEP_MAX


func _update_lever_rect() -> void:
	var vp := get_viewport().get_visible_rect().size
	lever_rect = Rect2(vp.x - 150.0, 140.0, 120.0, vp.y - 280.0)


func _update_engine(delta: float) -> void:
	wep_active = throttle > 1.0 and not overheated
	if wep_active:
		engine_heat = minf(engine_heat + delta * 0.02, 1.0)
		if engine_heat >= 1.0:
			overheated = true
	else:
		engine_heat = maxf(engine_heat - delta * 0.06, 0.0)
		if overheated and engine_heat < 0.35:
			overheated = false
	if overheated:
		throttle = minf(throttle, 1.0)


func _update_flight(delta: float) -> void:
	if steer_index == -1:
		cursor = cursor.lerp(Vector2.ZERO, 1.0 - exp(-CURSOR_RECENTRAL_SPEED * delta))
	var authority: float = 0.4 if flight.stalled else 1.0
	var desired_local := Vector3(
		cursor.x * MAX_STEER_ANGLE * damage.yaw_authority * authority,
		-cursor.y * MAX_STEER_ANGLE * damage.pitch_authority * authority,
		-1.0).normalized()
	var desired_world := (plane.global_basis * desired_local).normalized()
	var fwd := -plane.global_basis.z
	var angle := fwd.angle_to(desired_world)
	if angle > 0.0001:
		var axis := fwd.cross(desired_world)
		if axis.length_squared() > 0.000001:
			axis = axis.normalized()
			var step := minf(angle, TURN_RATE * delta)
			plane.global_basis = (Basis(axis, step) * plane.global_basis).orthonormalized()
	plane.rotate_object_local(Vector3.BACK, -cursor.x * ROLL_RATE * damage.roll_authority * authority * delta)
	plane.rotate_object_local(Vector3.BACK, damage.roll_bias * delta)

	engine_throttle = move_toward(engine_throttle, throttle, delta * 1.5)
	var forward := -plane.global_basis.z
	var wep_power := 1.08 if wep_active else 1.0
	flight.step(delta, engine_throttle * wep_power, forward.y, damage.thrust_factor, damage.drag_factor, damage.lift_factor)
	speed = flight.speed
	plane.global_position += forward * speed * delta + Vector3.DOWN * flight.sink * delta
	plane.global_position.y = minf(plane.global_position.y, 3000.0)
	if plane.global_position.y < 2.0:
		_crash()
	_animate_model(delta)


func _animate_model(delta: float) -> void:
	var prop := plane.find_child("Prop", true, false)
	if prop != null:
		prop.rotate_object_local(Vector3.BACK, delta * (20.0 + engine_throttle * 60.0))
	var ailerons := plane.find_children("Aileron*", "Node3D", true, false)
	for a in ailerons:
		var side := 1.0 if String(a.name).ends_with("L") else -1.0
		a.rotation.x = cursor.x * 0.35 * side
	var elevator := plane.find_child("Elevator", true, false)
	if elevator != null:
		elevator.rotation.x = cursor.y * 0.35
	var rudder := plane.find_child("Rudder", true, false)
	if rudder != null:
		rudder.rotation.y = cursor.x * 0.2


func _update_camera(delta: float) -> void:
	var look_q := Quaternion(Vector3.UP, look_yaw) * Quaternion(Vector3.RIGHT, look_pitch)
	if view_mode == "cockpit":
		camera.global_position = plane.to_global(Vector3(0, 0.55, 0.15))
		camera.global_basis = (plane.global_basis * Basis(look_q)).orthonormalized()
	else:
		var cam_basis: Basis = plane.global_basis * Basis(look_q)
		var desired: Vector3 = plane.global_position + cam_basis * Vector3(0, 2.4, 9.0)
		var t := 1.0 - exp(-8.0 * delta)
		camera.global_position = camera.global_position.lerp(desired, t)
		camera.global_basis = camera.global_basis.slerp(cam_basis, t).orthonormalized()


func _build_world() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.15, 0.3, 0.55)
	sky_mat.sky_horizon_color = Color(0.65, 0.72, 0.8)
	sky_mat.ground_bottom_color = Color(0.02, 0.08, 0.13)
	sky_mat.ground_horizon_color = Color(0.65, 0.72, 0.8)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.65, 0.72, 0.8)
	env.fog_density = 0.00025
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.1
	add_child(sun)
	ocean_mat = ocean_material()
	ocean_mat.set_shader_parameter("sun_dir", sun.global_basis.z.normalized())


func ocean_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ocean.gdshader")
	return mat


func _build_plane() -> void:
	plane = Node3D.new()
	plane.name = "Player"
	var model := BF2CModel.build()
	plane.add_child(model)
	add_child(plane)
	plane.position = Vector3(0, 300, 0)
	_build_damage(model)


func _build_damage(model: Node3D) -> void:
	damage = DamageSystem.new()
	add_child(damage)
	damage.setup(plane)
	damage.register("fuselage", model.find_child("Fuselage", true, false) as Node3D)
	damage.register("engine", model.find_child("Engine", true, false) as Node3D, "fuselage")
	damage.register("prop", model.find_child("Prop", true, false) as Node3D, "engine")
	damage.register("wingL", model.find_child("WingL", true, false) as Node3D, "fuselage")
	damage.register("wingR", model.find_child("WingR", true, false) as Node3D, "fuselage")
	damage.register("aileronUL", model.find_child("AileronUL", true, false) as Node3D, "wingL")
	damage.register("aileronLL", model.find_child("AileronLL", true, false) as Node3D, "wingL")
	damage.register("aileronUR", model.find_child("AileronUR", true, false) as Node3D, "wingR")
	damage.register("aileronLR", model.find_child("AileronLR", true, false) as Node3D, "wingR")
	damage.register("stabilizer", model.find_child("Stabilizer", true, false) as Node3D, "fuselage")
	damage.register("elevator", model.find_child("Elevator", true, false) as Node3D, "stabilizer")
	damage.register("fin", model.find_child("Fin", true, false) as Node3D, "fuselage")
	damage.register("rudder", model.find_child("Rudder", true, false) as Node3D, "fin")
	damage.destroyed.connect(_on_destroyed)


func get_damage_warnings() -> String:
	var warnings: Array[String] = []
	if damage == null:
		return ""
	for id in ["engine", "wingL", "wingR", "elevator", "rudder", "fuselage"]:
		if not damage.components.has(id):
			continue
		var c: Dictionary = damage.components[id]
		if not c["attached"] or c["integrity"] < 0.5:
			warnings.append(id.to_upper())
	return ", ".join(warnings)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.current = true
	add_child(camera)
	camera.global_position = plane.global_position + Vector3(0, 3, 10)
	camera.global_basis = plane.global_basis


func _build_ocean() -> void:
	ocean = MeshInstance3D.new()
	ocean.name = "Ocean"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(OCEAN_SIZE, OCEAN_SIZE)
	mesh.subdivide_width = 256
	mesh.subdivide_depth = 256
	ocean.mesh = mesh
	ocean.material_override = ocean_mat
	add_child(ocean)


func _build_shadow() -> void:
	shadow = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(9.6, 7.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0, 0, 0, 0.3)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadow.mesh = quad
	shadow.material_override = mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)


func _update_shadow() -> void:
	var wh := wave_height(plane.global_position.x, plane.global_position.z)
	shadow.global_position = Vector3(plane.global_position.x, wh + 0.2, plane.global_position.z)
	var forward := -plane.global_basis.z
	var heading := atan2(forward.x, forward.z)
	shadow.global_basis = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -PI / 2)
	var alt := maxf(plane.global_position.y - wh, 0.0)
	var s := clampf(1.0 + alt * 0.02, 1.0, 4.0)
	shadow.scale = Vector3(s, s, s)
	var mat := shadow.material_override as StandardMaterial3D
	mat.albedo_color.a = clampf(0.35 - alt * 0.0015, 0.04, 0.35)


func wave_height(x: float, z: float) -> float:
	var t := float(Time.get_ticks_msec()) / 1000.0
	var h := 0.0
	h += sin((x * 0.96 + z * 0.28) * 0.045 + t * 0.9) * 0.9
	h += sin((x * -0.35 + z * 0.94) * 0.07 + t * 1.3) * 0.45
	h += sin((x * 0.7 - z * 0.7) * 0.11 + t * 1.8) * 0.18
	return h


func _crash() -> void:
	if crashed:
		return
	crashed = true
	var wh := wave_height(plane.global_position.x, plane.global_position.z)
	PlaneFactory.spawn_splash(self, Vector3(plane.global_position.x, wh, plane.global_position.z))
	for id in damage.components.keys():
		damage.apply_damage(id, 1.0)
	plane.visible = false
	speed = 0.0
	hud.show_message("SPLASH DOWN", "Tap RESET or press R")


func _on_destroyed() -> void:
	if crashed:
		return
	crashed = true
	PlaneFactory.spawn_explosion(self, plane.global_position, Color(1.0, 0.6, 0.2))
	for id in damage.components.keys():
		damage.apply_damage(id, 1.0)
	plane.visible = false
	speed = 0.0
	hud.show_message("AIRCRAFT DESTROYED", "Tap RESET or press R")
