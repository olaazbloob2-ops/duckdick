extends Node3D

signal died

const BulletScript = preload("res://scripts/bullet.gd")
const PlaneFactory = preload("res://scripts/plane_factory.gd")

const MAX_SPEED := 90.0
const MIN_SPEED := 25.0

var health := 100.0
var throttle := 0.6
var speed := 55.0
var dead := false
var fire_cooldown := 0.0
var gun_side := 1.0


func _ready() -> void:
	add_to_group("player")
	add_child(PlaneFactory.build_plane(Color(0.32, 0.38, 0.45), Color(0.95, 0.5, 0.1), Color(0.4, 0.7, 1.0)))


func _process(delta: float) -> void:
	if dead:
		return
	_handle_flight(delta)
	_handle_weapons(delta)
	if global_position.y < 2.5:
		die()


func _handle_flight(delta: float) -> void:
	var pitch := 0.0
	if Input.is_physical_key_pressed(KEY_S):
		pitch += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		pitch -= 1.0
	var roll := 0.0
	if Input.is_physical_key_pressed(KEY_A):
		roll += 1.0
	if Input.is_physical_key_pressed(KEY_D):
		roll -= 1.0
	var yaw := 0.0
	if Input.is_physical_key_pressed(KEY_Q):
		yaw += 1.0
	if Input.is_physical_key_pressed(KEY_E):
		yaw -= 1.0
	var authority := clampf(speed / MAX_SPEED, 0.35, 1.0)
	rotate_object_local(Vector3.RIGHT, pitch * 1.8 * authority * delta)
	rotate_object_local(Vector3.BACK, roll * 2.6 * authority * delta)
	rotate_object_local(Vector3.UP, yaw * 1.1 * authority * delta)

	if Input.is_physical_key_pressed(KEY_SHIFT):
		throttle = minf(throttle + 0.55 * delta, 1.0)
	if Input.is_physical_key_pressed(KEY_CTRL):
		throttle = maxf(throttle - 0.55 * delta, 0.0)

	var target_speed := lerpf(MIN_SPEED, MAX_SPEED, throttle)
	speed = move_toward(speed, target_speed, 30.0 * delta)
	var forward := -global_basis.z
	var sink := (1.0 - speed / MAX_SPEED) * 10.0
	global_position += (forward * speed + Vector3.DOWN * sink) * delta
	global_position.y = minf(global_position.y, 1500.0)


func _handle_weapons(delta: float) -> void:
	fire_cooldown -= delta
	if fire_cooldown <= 0.0 and Input.is_physical_key_pressed(KEY_SPACE):
		fire_cooldown = 0.09
		gun_side = -gun_side
		var muzzle := to_global(Vector3(2.8 * gun_side, -0.1, -0.6))
		_spawn_bullet(muzzle, -global_basis.z)


func _spawn_bullet(muzzle: Vector3, dir: Vector3) -> void:
	var b = BulletScript.new()
	b.team = "player"
	b.damage = 10.0
	get_parent().add_child(b)
	b.global_position = muzzle
	b.setup(dir, 360.0)


func take_damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	if health <= 0.0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	health = 0.0
	PlaneFactory.spawn_explosion(get_parent(), global_position, Color(1.0, 0.6, 0.2))
	visible = false
	set_process(false)
	died.emit()
