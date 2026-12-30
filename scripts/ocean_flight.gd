extends Node3D

const BF2CModel = preload("res://scripts/bf2c_model.gd")
const OceanHud = preload("res://scripts/ocean_hud.gd")
const PlaneFactory = preload("res://scripts/plane_factory.gd")

const STEER_SENSITIVITY := 1.6
const MAX_STEER_ANGLE := 0.55
const TURN_RATE := 2.4
const CURSOR_RECENTRAL_SPEED := 4.0
const WEP_MAX := 1.1
const OCEAN_SIZE := 6000.0

var spec
var plane: Node3D
var camera: Camera3D
var ocean: MeshInstance3D
var ocean_mat: ShaderMaterial
var hud

var throttle := 0.75
var speed := 60.0
var cursor := Vector2.ZERO
var bank := 0.0
var engine_heat := 0.0
var overheated := false
var crashed := false
var wep_active := false

var steer_index := -1
var lever_index := -1
var lever_rect := Rect2()


func _ready() -> void:
	spec = load("res://data/bf2c1.tres")
	_build_world()
	_build_plane()
	_build_camera()
	_build_ocean()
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


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if lever_rect.has_point(event.position):
				lever_index = event.index
				_throttle_from_y(event.position.y)
			else:
				steer_index = event.index
		elif event.index == lever_index:
			lever_index = -1
		elif event.index == steer_index:
			steer_index = -1
	elif event is InputEventScreenDrag:
		var vp := get_viewport().get_visible_rect().size
		if event.index == lever_index:
			_throttle_from_y(event.position.y)
		elif event.index == steer_index:
			cursor += event.relative * STEER_SENSITIVITY * 2.0 / vp
			if cursor.length() > 1.0:
				cursor = cursor.normalized()


func _throttle_from_y(y: float) -> void:
	throttle = clampf((lever_rect.end.y - y) / lever_rect.size.y, 0.0, 1.0) * WEP_MAX


func _update_lever_rect() -> void:
	var vp := get_viewport().get_visible_rect().size
	lever_rect = Rect2(vp.x - 150.0, 140.0, 120.0, vp.y - 280.0)


func _update_engine(delta: float) -> void:
	wep_active = throttle > 1.0 and not overheated
	if wep_active:
		engine_heat = minf(engine_heat + delta * 0.22, 1.0)
		if engine_heat >= 1.0:
			overheated = true
	else:
		engine_heat = maxf(engine_heat - delta * 0.12, 0.0)
		if overheated and engine_heat < 0.35:
			overheated = false
	if overheated:
		throttle = minf(throttle, 1.0)


func _update_flight(delta: float) -> void:
	if steer_index == -1:
		cursor = cursor.lerp(Vector2.ZERO, 1.0 - exp(-CURSOR_RECENTRAL_SPEED * delta))
	var desired_local := Vector3(cursor.x * MAX_STEER_ANGLE, cursor.y * MAX_STEER_ANGLE, -1.0).normalized()
	var desired_world := (camera.global_basis * desired_local).normalized()
	bank = lerpf(bank, -cursor.x * 0.85, 1.0 - exp(-6.0 * delta))
	var up_hint := Vector3.UP.rotated(desired_world, bank)
	var target_basis := PlaneFactory.basis_facing(desired_world, up_hint)
	plane.basis = plane.basis.slerp(target_basis, clampf(TURN_RATE * delta, 0.0, 1.0)).orthonormalized()

	var forward := -plane.global_basis.z
	var max_speed: float = spec.max_speed_kph / 3.6
	var target_speed := lerpf(25.0, max_speed, clampf(throttle, 0.0, 1.0))
	if wep_active:
		target_speed = max_speed * 1.08
	speed = move_toward(speed, target_speed, 12.0 * delta)
	speed -= forward.y * 9.81 * 0.55 * delta

	var stall: float = spec.stall_speed_kph / 3.6
	if speed < stall:
		speed = maxf(speed, 18.0)
		var stall_basis := PlaneFactory.basis_facing((forward + Vector3.DOWN * 0.8).normalized(), Vector3.UP)
		plane.basis = plane.basis.slerp(stall_basis, clampf(1.5 * delta, 0.0, 1.0)).orthonormalized()

	plane.global_position += forward * speed * delta
	plane.global_position.y = minf(plane.global_position.y, 3000.0)
	if plane.global_position.y < 2.0:
		_crash()
	_animate_model(delta)


func _animate_model(delta: float) -> void:
	var prop := plane.find_child("Prop", true, false)
	if prop != null:
		prop.rotate_object_local(Vector3.BACK, delta * (20.0 + throttle * 60.0))
	var ailerons := plane.find_children("Aileron*", "Node3D", true, false)
	for a in ailerons:
		var side := 1.0 if String(a.name).ends_with("L") else -1.0
		a.rotation.x = cursor.x * 0.35 * side
	var elevator := plane.find_child("Elevator", true, false)
	if elevator != null:
		elevator.rotation.x = -cursor.y * 0.35
	var rudder := plane.find_child("Rudder", true, false)
	if rudder != null:
		rudder.rotation.y = bank * 0.25


func _update_camera(delta: float) -> void:
	var desired: Vector3 = plane.to_global(Vector3(0, 2.4, 9.0))
	var t := 1.0 - exp(-5.0 * delta)
	camera.global_position = camera.global_position.lerp(desired, t)
	var forward := -plane.global_basis.z
	var look: Vector3 = plane.global_position + forward * 10.0
	look += plane.global_basis.x * cursor.x * 5.0 + plane.global_basis.y * cursor.y * 3.0
	var up := Vector3.UP
	if absf(forward.dot(Vector3.UP)) > 0.95:
		up = plane.global_basis.y
	camera.look_at(look, up)


func _build_world() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.15, 0.3, 0.55)
	sky_mat.sky_horizon_color = Color(0.65, 0.72, 0.8)
	sky_mat.ground_bottom_color = Color(0.05, 0.12, 0.18)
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
	plane.add_child(BF2CModel.build())
	add_child(plane)
	plane.position = Vector3(0, 300, 0)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.current = true
	add_child(camera)
	camera.global_position = plane.global_position + Vector3(0, 3, 10)


func _build_ocean() -> void:
	ocean = MeshInstance3D.new()
	ocean.name = "Ocean"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(OCEAN_SIZE, OCEAN_SIZE)
	mesh.subdivide_width = 128
	mesh.subdivide_depth = 128
	ocean.mesh = mesh
	ocean.material_override = ocean_mat
	add_child(ocean)


func _crash() -> void:
	if crashed:
		return
	crashed = true
	speed = 0.0
	PlaneFactory.spawn_explosion(self, plane.global_position, Color(0.7, 0.8, 0.9))
	plane.visible = false
	hud.show_message("SPLASH DOWN", "Tap RESET or press R")
