extends RefCounted

const RHO := 1.225
const G := 9.81

var mass := 2066.0
var power_w := 574000.0
var prop_eff := 0.8
var wing_area := 22.0
var aspect := 6.0
var oswald := 0.8
var cd0_area := 0.75
var cl_max := 1.4

var speed := 60.0
var sink := 0.0
var stalled := false


func step(delta: float, throttle: float, forward_y: float, thrust_factor: float, drag_factor: float, lift_factor: float) -> void:
	var v := maxf(speed, 1.0)
	var q := 0.5 * RHO * v * v
	var thrust := power_w * prop_eff * throttle * thrust_factor / v
	var eff_cl_max := cl_max * clampf(lift_factor, 0.2, 1.0)
	var cl := mass * G / maxf(q * wing_area, 1.0)
	var cl_eff := minf(cl, eff_cl_max)
	var induced := cl_eff * cl_eff / (PI * aspect * oswald) * q * wing_area
	var drag := (cd0_area * q + induced) * drag_factor
	var accel := (thrust - drag) / mass - G * forward_y
	speed = maxf(speed + accel * delta, 0.0)
	stalled = cl > eff_cl_max and speed > 1.0
	var lift_accel := q * wing_area * cl_eff / mass
	if stalled:
		sink = minf(sink + (G - lift_accel) * delta, 30.0)
	else:
		sink = move_toward(sink, 0.0, G * delta)
