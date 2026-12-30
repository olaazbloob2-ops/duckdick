extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const HudScript = preload("res://scripts/hud.gd")

const COMBAT_RADIUS := 3200.0

var player
var enemies: Array = []
var hud
var chase_camera: Camera3D
var game_over := false


func _ready() -> void:
	_build_world()
	_build_player()
	_build_enemies()
	_build_camera()
	hud = HudScript.new()
	add_child(hud)
	hud.setup(player, self)
	hud.set_enemies(enemies.size())
	hud.show_message("DOGFIGHT", "Destroy all enemy aircraft", 3.0)


func _process(delta: float) -> void:
	_update_camera(delta)
	_update_bounds(delta)
	if game_over and Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
	elif Input.is_physical_key_pressed(KEY_ESCAPE):
		get_tree().quit()


func _build_world() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.15, 0.3, 0.55)
	sky_mat.sky_horizon_color = Color(0.65, 0.72, 0.8)
	sky_mat.ground_bottom_color = Color(0.12, 0.14, 0.16)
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
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 500.0
	add_child(sun)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(40000, 40000)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.22, 0.26, 0.2)
	ground_mat.roughness = 1.0
	ground.mesh = ground_mesh
	ground.material_override = ground_mat
	add_child(ground)

	seed(7)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.32, 0.33, 0.3)
	rock_mat.roughness = 1.0
	for i in 60:
		var rock := MeshInstance3D.new()
		var box := BoxMesh.new()
		var s := randf_range(4.0, 14.0)
		box.size = Vector3(s, randf_range(3.0, 10.0), s)
		rock.mesh = box
		rock.material_override = rock_mat
		var angle := randf() * TAU
		var radius := randf_range(200.0, 3000.0)
		rock.position = Vector3(cos(angle) * radius, box.size.y * 0.5 - 1.0, sin(angle) * radius)
		rock.rotation.y = randf() * TAU
		add_child(rock)


func _build_player() -> void:
	player = PlayerScript.new()
	player.position = Vector3(0, 250, 600)
	add_child(player)
	player.died.connect(_on_player_died)


func _build_enemies() -> void:
	var spawns := [Vector3(0, 320, -200), Vector3(-500, 260, 100), Vector3(450, 360, 250)]
	for spawn in spawns:
		var e = EnemyScript.new()
		e.position = spawn
		e.target = player
		add_child(e)
		e.destroyed.connect(_on_enemy_destroyed.bind(e))
		enemies.append(e)


func _build_camera() -> void:
	chase_camera = Camera3D.new()
	chase_camera.fov = 65.0
	chase_camera.current = true
	add_child(chase_camera)
	chase_camera.global_position = player.global_position + Vector3(0, 3, 10)


func _update_camera(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var desired: Vector3 = player.to_global(Vector3(0, 2.6, 9.0))
	var t := 1.0 - exp(-6.0 * delta)
	chase_camera.global_position = chase_camera.global_position.lerp(desired, t)
	var look_target: Vector3 = player.global_position - player.global_basis.z * 14.0
	chase_camera.look_at(look_target, player.global_basis.y)
	chase_camera.fov = lerpf(chase_camera.fov, 60.0 + 18.0 * (player.speed / 90.0), t)


func _update_bounds(delta: float) -> void:
	if game_over or player == null or not is_instance_valid(player) or player.dead:
		return
	var flat := Vector2(player.global_position.x, player.global_position.z)
	if flat.length() > COMBAT_RADIUS:
		hud.show_warning("RETURN TO COMBAT AREA")
		player.take_damage(6.0 * delta)
	else:
		hud.show_warning("")


func _on_player_died() -> void:
	if game_over:
		return
	game_over = true
	_freeze_combat()
	hud.show_game_over(false)


func _on_enemy_destroyed(enemy) -> void:
	enemies.erase(enemy)
	if game_over:
		return
	hud.set_enemies(enemies.size())
	if enemies.is_empty():
		game_over = true
		_freeze_combat()
		hud.show_game_over(true)


func _freeze_combat() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.set_process(false)
	for b in get_tree().get_nodes_in_group("bullets"):
		b.queue_free()
