extends Node

var failures: Array[String] = []


func _ready() -> void:
	var mode := "death"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	_check(main.enemies.size() == 3, "3 enemies spawned")
	_check(main.player != null, "player exists")
	if mode == "victory":
		for e in main.enemies.duplicate():
			e.take_damage(100.0)
		await get_tree().create_timer(0.5).timeout
		_check(main.enemies.is_empty(), "all enemies destroyed")
		_check(main.game_over, "game over on victory")
		_check(main.hud.message_label.text == "VICTORY", "victory message shown")
	else:
		var enemy = main.enemies[0]
		var b = load("res://scripts/bullet.gd").new()
		b.team = "player"
		b.damage = 10.0
		main.add_child(b)
		b.global_position = enemy.global_position + Vector3(0, 0, 5)
		b.setup(Vector3.FORWARD, 300.0)
		await get_tree().create_timer(0.3).timeout
		_check(is_equal_approx(enemy.health, 20.0), "bullet hit damages enemy (health=%s)" % enemy.health)
		enemy.take_damage(100.0)
		await get_tree().create_timer(0.3).timeout
		_check(main.enemies.size() == 2, "enemy removal updates list")
		_check(main.hud.enemies_label.text == "ENEMIES 2", "HUD enemy count updated")
		main.player.take_damage(100.0)
		await get_tree().create_timer(0.3).timeout
		_check(main.player.dead, "player died")
		_check(main.game_over, "game over on player death")
		_check(main.hud.message_label.text == "GAME OVER", "game over message shown")
	for f in failures:
		print("FAIL: ", f)
	if failures.is_empty():
		print("SMOKE TEST PASS (mode=", mode, ")")
	get_tree().quit()


func _check(condition: bool, name: String) -> void:
	if not condition:
		failures.append(name)
	else:
		print("ok: ", name)
