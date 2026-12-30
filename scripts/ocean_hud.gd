extends CanvasLayer

const WEP_MAX := 1.1

var ocean

var speed_label: Label
var alt_label: Label
var throttle_label: Label
var wep_label: Label
var heat_bg: ColorRect
var heat_fill: ColorRect
var message_label: Label
var sub_label: Label
var warning_label: Label
var damage_label: Label
var help_label: Label
var dmg_button: Button
var dmg_panel: VBoxContainer
var cursor_h: ColorRect
var cursor_v: ColorRect
var lever_track: ColorRect
var lever_fill: ColorRect
var lever_wep_fill: ColorRect
var lever_handle: ColorRect
var lever_wep_zone: ColorRect
var lever_wep_caption: Label


func _ready() -> void:
	layer = 10
	_build_telemetry()
	_build_lever()
	_build_cursor()
	_build_messages()
	var reset := Button.new()
	reset.text = "RESET"
	reset.position = Vector2(1280 - 120, 16)
	reset.size = Vector2(104, 44)
	reset.add_theme_font_size_override("font_size", 18)
	reset.pressed.connect(_on_reset)
	add_child(reset)
	var view_btn := Button.new()
	view_btn.text = "VIEW"
	view_btn.position = Vector2(1280 - 120, 68)
	view_btn.size = Vector2(104, 44)
	view_btn.add_theme_font_size_override("font_size", 18)
	view_btn.pressed.connect(_on_view)
	add_child(view_btn)
	dmg_button = Button.new()
	dmg_button.text = "DMG"
	dmg_button.position = Vector2(1280 - 120, 120)
	dmg_button.size = Vector2(104, 44)
	dmg_button.add_theme_font_size_override("font_size", 18)
	dmg_button.pressed.connect(_on_dmg_toggle)
	add_child(dmg_button)
	_build_damage_panel()
	var tw := create_tween()
	tw.tween_interval(12.0)
	tw.tween_property(help_label, "modulate:a", 0.0, 2.0)


func setup(o) -> void:
	ocean = o


func _process(_delta: float) -> void:
	if ocean == null or not is_instance_valid(ocean):
		return
	var vp := get_viewport().get_visible_rect().size
	speed_label.text = "SPD %03d km/h" % int(ocean.speed * 3.6)
	alt_label.text = "ALT %04d m" % int(ocean.plane.global_position.y)
	throttle_label.text = "THR %03d%%" % int(ocean.throttle * 100.0)
	wep_label.visible = ocean.wep_active
	warning_label.text = "OVERHEAT - POWER CUT" if ocean.overheated else ""
	var dw: String = ocean.get_damage_warnings()
	damage_label.text = "DAMAGE: " + dw if dw != "" else ""
	heat_fill.size = Vector2(180.0 * ocean.engine_heat, 8)
	heat_fill.visible = ocean.engine_heat > 0.01
	heat_bg.visible = heat_fill.visible
	var cpos: Vector2 = vp * 0.5 + ocean.cursor * vp * 0.4
	cursor_h.position = cpos + Vector2(-14, -1)
	cursor_v.position = cpos + Vector2(-1, -14)
	_update_lever()


func show_message(text: String, sub: String) -> void:
	message_label.text = text
	sub_label.text = sub


func _update_lever() -> void:
	var r: Rect2 = ocean.lever_rect
	if r.size.y <= 0.0:
		return
	var track_w := 56.0
	var track_x := r.position.x + (r.size.x - track_w) * 0.5
	lever_track.position = Vector2(track_x, r.position.y)
	lever_track.size = Vector2(track_w, r.size.y)
	lever_wep_zone.position = Vector2(track_x, r.position.y)
	lever_wep_zone.size = Vector2(track_w, r.size.y * (0.1 / WEP_MAX))
	lever_wep_caption.position = Vector2(track_x - 46, r.position.y + 2)
	var normal_h: float = r.size.y * minf(ocean.throttle, 1.0) / WEP_MAX
	lever_fill.position = Vector2(track_x, r.end.y - normal_h)
	lever_fill.size = Vector2(track_w, normal_h)
	if ocean.throttle > 1.0:
		var wep_h: float = r.size.y * (ocean.throttle - 1.0) / WEP_MAX
		lever_wep_fill.visible = true
		lever_wep_fill.position = Vector2(track_x, r.position.y + lever_wep_zone.size.y)
		lever_wep_fill.size = Vector2(track_w, maxf(wep_h - lever_wep_zone.size.y, 0.0))
	else:
		lever_wep_fill.visible = false
	var handle_y: float = r.end.y - r.size.y * ocean.throttle / WEP_MAX
	lever_handle.position = Vector2(track_x - 8, handle_y - 4)
	lever_handle.size = Vector2(track_w + 16, 8)


func _build_telemetry() -> void:
	var panel := ColorRect.new()
	panel.color = Color(0.05, 0.07, 0.09, 0.45)
	panel.position = Vector2(16, 16)
	panel.size = Vector2(280, 196)
	add_child(panel)

	add_child(_label("CURTISS BF2C-1 GOSHAWK", Vector2(28, 26), 16, Color(0.85, 0.9, 0.95)))
	add_child(_label("RANK I - USA - US NAVY", Vector2(28, 48), 12, Color(0.6, 0.68, 0.75)))
	speed_label = _label("SPD 000 km/h", Vector2(28, 76), 20, Color(0.9, 0.95, 1.0))
	add_child(speed_label)
	alt_label = _label("ALT 0000 m", Vector2(28, 106), 20, Color(0.9, 0.95, 1.0))
	add_child(alt_label)
	throttle_label = _label("THR 000%", Vector2(28, 136), 20, Color(0.95, 0.75, 0.3))
	add_child(throttle_label)
	wep_label = _label("WEP", Vector2(150, 136), 20, Color(1.0, 0.25, 0.15))
	add_child(wep_label)
	heat_bg = ColorRect.new()
	heat_bg.color = Color(0.15, 0.17, 0.2, 0.9)
	heat_bg.position = Vector2(28, 176)
	heat_bg.size = Vector2(184, 12)
	add_child(heat_bg)
	heat_fill = ColorRect.new()
	heat_fill.color = Color(1.0, 0.35, 0.1)
	heat_fill.position = Vector2(30, 178)
	heat_fill.size = Vector2(180, 8)
	add_child(heat_fill)
	add_child(_label("ENGINE HEAT", Vector2(28, 192), 11, Color(0.6, 0.68, 0.75)))


func _build_lever() -> void:
	lever_track = ColorRect.new()
	lever_track.color = Color(0.08, 0.1, 0.12, 0.65)
	add_child(lever_track)
	lever_wep_zone = ColorRect.new()
	lever_wep_zone.color = Color(0.8, 0.1, 0.08, 0.45)
	add_child(lever_wep_zone)
	lever_fill = ColorRect.new()
	lever_fill.color = Color(0.85, 0.6, 0.15, 0.9)
	add_child(lever_fill)
	lever_wep_fill = ColorRect.new()
	lever_wep_fill.color = Color(0.95, 0.15, 0.1, 0.95)
	add_child(lever_wep_fill)
	lever_handle = ColorRect.new()
	lever_handle.color = Color(0.9, 0.92, 0.95, 0.95)
	add_child(lever_handle)
	lever_wep_caption = _label("WEP", Vector2.ZERO, 14, Color(1.0, 0.3, 0.2))
	add_child(lever_wep_caption)


func _build_cursor() -> void:
	var c := Color(1, 1, 1, 0.8)
	cursor_h = ColorRect.new()
	cursor_h.size = Vector2(28, 2)
	cursor_h.color = c
	add_child(cursor_h)
	cursor_v = ColorRect.new()
	cursor_v.size = Vector2(2, 28)
	cursor_v.color = c
	add_child(cursor_v)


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
	damage_label = _label("", Vector2(0, 144), 20, Color(1, 0.6, 0.2))
	damage_label.size = Vector2(1280, 34)
	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(damage_label)
	help_label = _label("1 finger: steer/throttle   2 fingers or right-drag: look   VIEW: cockpit", Vector2(20, 688), 15, Color(0.85, 0.9, 0.95, 0.8))
	add_child(help_label)


func _on_reset() -> void:
	ocean.get_tree().reload_current_scene()


func _on_view() -> void:
	ocean.toggle_view()


func _build_damage_panel() -> void:
	dmg_panel = VBoxContainer.new()
	dmg_panel.position = Vector2(16, 220)
	dmg_panel.add_theme_constant_override("separation", 6)
	add_child(dmg_panel)
	for entry in [["WING L", "wingL"], ["WING R", "wingR"], ["ENGINE", "engine"], ["ELEVATOR", "elevator"], ["RUDDER", "rudder"], ["FUSELAGE", "fuselage"]]:
		var btn := Button.new()
		btn.text = str(entry[0])
		btn.custom_minimum_size = Vector2(140, 40)
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(_on_damage_button.bind(str(entry[1])))
		dmg_panel.add_child(btn)
	dmg_panel.visible = false


func _on_dmg_toggle() -> void:
	dmg_panel.visible = not dmg_panel.visible


func _on_damage_button(id: String) -> void:
	ocean.damage_component(id)


func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
