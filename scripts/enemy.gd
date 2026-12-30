extends Node3D

signal destroyed

const BulletScript = preload("res://scripts/bullet.gd")
const PlaneFactory = preload("res://scripts/plane_factory.gd")

var target: Node3D
var health := 30.0
var speed := 55.0
var dead := false
var fire_cooldown := 0.0
var turn_rate := 1.2
var fire_dot := 0.985
var orbit_sign := 1.0


func _ready() -> void:
	add_to_group("enemies")
	add_child(PlaneFactory.build_plane(Color(0.36, 0.28, 0.28), Color(0.75, 0.12, 0.12), Color(1.0, 0.3, 0.1)))
	turn_rate = randf_range(0.9, 1.4)
	fire_dot = randf_range(0.975, 0.99)
	orbit_sign = 1.0 if randf() > 0.5 else -1.0
	fire_cooldown = randf_range(0.5, 2.0)


func _process(delta: float) -> void:
	if dead or target == null or not is_instance_valid(target):
		return
	var to_target: Vector3 = target.global_position - global_position
	var dist := to_target.length()
	if dist < 0.01:
		return
	var dir_to := to_target / dist
	var desired := dir_to
	if dist < 80.0:
		desired = (-dir_to + Vector3.UP * 0.4).normalized()
	elif dist < 170.0:
		desired = (dir_to + global_basis.x * (0.7 * orbit_sign)).normalized()
	if global_position.y < 60.0:
		desired = (desired + Vector3.UP * 1.5).normalized()
	elif global_position.y > 900.0:
		desired = (desired + Vector3.DOWN).normalized()
	var target_basis := PlaneFactory.basis_facing(desired, Vector3.UP)
	basis = basis.slerp(target_basis, clampf(turn_rate * delta, 0.0, 1.0)).orthonormalized()

	var target_speed := 55.0
	if dist > 250.0:
		target_speed = 75.0
	elif dist < 100.0:
		target_speed = 42.0
	speed = move_toward(speed, target_speed, 20.0 * delta)
	global_position += -global_basis.z * speed * delta

	if global_position.y < 2.5:
		die()
		return

	fire_cooldown -= delta
	if dist < 260.0 and fire_cooldown <= 0.0 and (-global_basis.z).dot(dir_to) > fire_dot:
		fire_cooldown = randf_range(0.22, 0.4)
		_fire(dir_to)


func _fire(dir_to: Vector3) -> void:
	var spread := 0.02
	var dir := (dir_to + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	var b = BulletScript.new()
	b.team = "enemy"
	b.damage = 5.0
	get_parent().add_child(b)
	b.global_position = to_global(Vector3(0, 0, -3.2))
	b.setup(dir, 300.0)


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
	remove_from_group("enemies")
	PlaneFactory.spawn_explosion(get_parent(), global_position, Color(1.0, 0.4, 0.1))
	destroyed.emit()
	queue_free()
