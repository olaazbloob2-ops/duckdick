extends CanvasLayer

var player
var main

var health_fill: ColorRect
var throttle_fill: ColorRect
var speed_label: Label
var alt_label: Label
var enemies_label: Label
var message_label: Label
var sub_label: Label
var warning_label: Label
var help_label: Label

var message_timer := 0.0


func _ready() -> void:
	layer = 10
	_build_telemetry()
	_build_crosshair()
	_build_messages()
	var tw := create_tween()
	tw.tween_interval(12.0)
	tw.tween_property(help_label, "modulate:a", 0.0, 2.0)


func setup(p, m) -> void:
	player = p
	main = m


func _process(delta: float) -> void:
	if player != null and is_instance_valid(player):
		var hp := clampf(player.health / 100.0, 0.0, 1.0)
		health_fill.size = Vector2(208.0 * hp, 12)
		health_fill.color = Color(0.25, 0.8, 0.35).lerp(Color(0.9, 0.15, 0.1), 1.0 - hp)
		throttle_fill.size = Vector2(208.0 * player.throttle, 6)
		speed_label.text = "SPD %03d" % int(player.speed)
		alt_label.text = "ALT %04d" % int(player.global_position.y)
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.text = ""
			sub_label.text = ""


func show_message(text: String, sub: String, duration: float) -> void:
	message_label.text = text
	sub_label.text = sub
	message_timer = duration


func show_game_over(victory: bool) -> void:
	message_label.text = "VICTORY" if victory else "GAME OVER"
	sub_label.text = "Press R to restart"
	message_timer = -1.0


func set_enemies(count: int) -> void:
	enemies_label.text = "ENEMIES %d" % count


func show_warning(text: String) -> void:
	warning_label.text = text


func _build_telemetry() -> void:
	var panel := ColorRect.new()
	panel.color = Color(0.05, 0.07, 0.09, 0.45)
	panel.position = Vector2(16, 16)
	panel.size = Vector2(236, 172)
	add_child(panel)

	add_child(_label("HULL", Vector2(28, 26), 14, Color(0.75, 0.8, 0.85)))
	var health_bg := ColorRect.new()
	health_bg.color = Color(0.15, 0.17, 0.2, 0.9)
	health_bg.position = Vector2(28, 46)
	health_bg.size = Vector2(212, 16)
	add_child(health_bg)
	health_fill = ColorRect.new()
	health_fill.color = Color(0.25, 0.8, 0.35)
	health_fill.position = Vector2(30, 48)
	health_fill.size = Vector2(208, 12)
	add_child(health_fill)

	add_child(_label("THROTTLE", Vector2(28, 74), 14, Color(0.75, 0.8, 0.85)))
	var throttle_bg := ColorRect.new()
	throttle_bg.color = Color(0.15, 0.17, 0.2, 0.9)
	throttle_bg.position = Vector2(28, 94)
	throttle_bg.size = Vector2(212, 10)
	add_child(throttle_bg)
	throttle_fill = ColorRect.new()
	throttle_fill.color = Color(0.95, 0.6, 0.15)
	throttle_fill.position = Vector2(30, 96)
	throttle_fill.size = Vector2(208, 6)
	add_child(throttle_fill)

	speed_label = _label("SPD 000", Vector2(28, 116), 18, Color(0.9, 0.95, 1.0))
	add_child(speed_label)
	alt_label = _label("ALT 0000", Vector2(140, 116), 18, Color(0.9, 0.95, 1.0))
	add_child(alt_label)

	enemies_label = _label("ENEMIES 3", Vector2(1280 - 236, 26), 20, Color(1.0, 0.55, 0.35))
	enemies_label.size = Vector2(220, 30)
	enemies_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(enemies_label)


func _build_crosshair() -> void:
	var c := Color(1, 1, 1, 0.75)
	_add_rect(Vector2(620, 359), Vector2(14, 2), c)
	_add_rect(Vector2(646, 359), Vector2(14, 2), c)
	_add_rect(Vector2(639, 340), Vector2(2, 14), c)
	_add_rect(Vector2(639, 366), Vector2(2, 14), c)
	_add_rect(Vector2(639, 359), Vector2(2, 2), c)


func _build_messages() -> void:
	message_label = _label("", Vector2(0, 250), 44, Color(1, 0.85, 0.4))
	message_label.size = Vector2(1280, 60)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(message_label)

	sub_label = _label("", Vector2(0, 316), 22, Color(0.9, 0.95, 1.0))
	sub_label.size = Vector2(1280, 36)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub_label)

	warning_label = _label("", Vector2(0, 110), 22, Color(1, 0.3, 0.2))
	warning_label.size = Vector2(1280, 34)
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(warning_label)

	help_label = _label("W/S pitch   A/D roll   Q/E yaw   Shift/Ctrl throttle   Space guns   Esc quit", Vector2(20, 688), 15, Color(0.85, 0.9, 0.95, 0.8))
	add_child(help_label)


func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _add_rect(pos: Vector2, size: Vector2, color: Color) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	add_child(r)
