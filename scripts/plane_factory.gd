extends RefCounted


static func build_plane(body_color: Color, accent_color: Color, engine_color: Color) -> Node3D:
	var root := Node3D.new()
	var body_mat := _mat(body_color, 0.55, 0.38)
	var accent_mat := _mat(accent_color, 0.35, 0.45)
	var dark_mat := _mat(Color(0.12, 0.13, 0.15), 0.7, 0.35)
	var glass_mat := _mat(Color(0.05, 0.1, 0.16), 0.9, 0.08)

	var fuselage := CylinderMesh.new()
	fuselage.top_radius = 0.42
	fuselage.bottom_radius = 0.55
	fuselage.height = 4.0
	fuselage.radial_segments = 16
	_add(root, fuselage, body_mat, Vector3(0, 0, 0), Vector3(PI / 2, 0, 0))

	var nose := CylinderMesh.new()
	nose.top_radius = 0.05
	nose.bottom_radius = 0.5
	nose.height = 1.4
	_add(root, nose, body_mat, Vector3(0, 0, -2.6), Vector3(-PI / 2, 0, 0))

	var canopy := SphereMesh.new()
	canopy.radius = 0.42
	canopy.height = 0.84
	var canopy_mi := _add(root, canopy, glass_mat, Vector3(0, 0.42, -0.6))
	canopy_mi.scale = Vector3(1.0, 0.65, 1.8)

	var wing := BoxMesh.new()
	wing.size = Vector3(7.2, 0.14, 1.5)
	_add(root, wing, body_mat, Vector3(0, -0.1, 0.1))

	var stripe := BoxMesh.new()
	stripe.size = Vector3(7.24, 0.16, 0.35)
	_add(root, stripe, accent_mat, Vector3(0, -0.1, -0.45))

	for side in [-1.0, 1.0]:
		var tip := BoxMesh.new()
		tip.size = Vector3(0.5, 0.18, 1.1)
		_add(root, tip, accent_mat, Vector3(3.4 * side, -0.1, 0.1))

	var stab := BoxMesh.new()
	stab.size = Vector3(2.8, 0.1, 0.8)
	_add(root, stab, body_mat, Vector3(0, 0.1, 2.1))

	var fin := BoxMesh.new()
	fin.size = Vector3(0.12, 1.3, 1.0)
	_add(root, fin, accent_mat, Vector3(0, 0.75, 2.1))

	var engine := CylinderMesh.new()
	engine.top_radius = 0.34
	engine.bottom_radius = 0.42
	engine.height = 0.9
	_add(root, engine, dark_mat, Vector3(0, 0, 2.35), Vector3(PI / 2, 0, 0))

	var glow_mat := _mat(Color(0.1, 0.1, 0.1), 0.0, 1.0)
	glow_mat.emission_enabled = true
	glow_mat.emission = engine_color
	glow_mat.emission_energy_multiplier = 3.0
	var glow := CylinderMesh.new()
	glow.top_radius = 0.28
	glow.bottom_radius = 0.28
	glow.height = 0.06
	_add(root, glow, glow_mat, Vector3(0, 0, 2.83), Vector3(PI / 2, 0, 0))

	var nav_red := _mat(Color(0.2, 0.05, 0.05), 0.0, 1.0)
	nav_red.emission_enabled = true
	nav_red.emission = Color(1.0, 0.1, 0.1)
	nav_red.emission_energy_multiplier = 2.0
	var nav_green := _mat(Color(0.05, 0.2, 0.05), 0.0, 1.0)
	nav_green.emission_enabled = true
	nav_green.emission = Color(0.1, 1.0, 0.2)
	nav_green.emission_energy_multiplier = 2.0
	var nav_mesh := SphereMesh.new()
	nav_mesh.radius = 0.09
	nav_mesh.height = 0.18
	_add(root, nav_mesh, nav_red, Vector3(-3.65, -0.05, 0.1))
	_add(root, nav_mesh, nav_green, Vector3(3.65, -0.05, 0.1))

	return root


static func basis_facing(forward: Vector3, up_hint: Vector3) -> Basis:
	var f := forward.normalized()
	var up := up_hint.normalized()
	if absf(f.dot(up)) > 0.99:
		up = Vector3.FORWARD if absf(f.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT
	var z_axis := -f
	var x_axis := up.cross(z_axis).normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)


static func spawn_explosion(parent: Node, pos: Vector3, color: Color) -> void:
	var flash := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.mesh = sphere
	flash.material_override = mat
	flash.position = pos
	parent.add_child(flash)
	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * 9.0, 0.45)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.tween_property(mat, "emission_energy_multiplier", 0.0, 0.45)
	tw.chain().tween_callback(flash.queue_free)

	var particles := CPUParticles3D.new()
	particles.position = pos
	particles.amount = 36
	particles.lifetime = 0.9
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.gravity = Vector3(0, -9.8, 0)
	particles.initial_velocity_min = 8.0
	particles.initial_velocity_max = 24.0
	particles.scale_amount_min = 0.4
	particles.scale_amount_max = 1.2
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.35
	pmesh.height = 0.7
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = color
	pmat.emission_enabled = true
	pmat.emission = color
	pmesh.material = pmat
	particles.mesh = pmesh
	parent.add_child(particles)
	particles.emitting = true
	var timer := parent.get_tree().create_timer(2.0)
	timer.timeout.connect(particles.queue_free)


static func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


static func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func spawn_splash(parent: Node, pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 1.1
	torus.rings = 32
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.88, 0.92, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.mesh = torus
	ring.material_override = mat
	ring.position = pos + Vector3(0, 0.3, 0)
	parent.add_child(ring)
	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(14, 14, 14), 1.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 1.2)
	tw.chain().tween_callback(ring.queue_free)

	var column := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.4
	cyl.bottom_radius = 1.4
	cyl.height = 7.0
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.85, 0.9, 0.95, 0.7)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	column.mesh = cyl
	column.material_override = cmat
	column.position = pos + Vector3(0, 3.0, 0)
	parent.add_child(column)
	var tw2 := parent.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(column, "scale", Vector3(1.6, 1.4, 1.6), 0.5)
	tw2.tween_property(cmat, "albedo_color:a", 0.0, 0.9)
	tw2.chain().tween_callback(column.queue_free)

	var particles := CPUParticles3D.new()
	particles.position = pos + Vector3(0, 0.5, 0)
	particles.amount = 60
	particles.lifetime = 1.4
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 25.0
	particles.gravity = Vector3(0, -9.8, 0)
	particles.initial_velocity_min = 8.0
	particles.initial_velocity_max = 18.0
	particles.scale_amount_min = 0.2
	particles.scale_amount_max = 0.6
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.25
	pmesh.height = 0.5
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.85, 0.9, 0.95)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmesh.material = pmat
	particles.mesh = pmesh
	parent.add_child(particles)
	particles.emitting = true
	var timer := parent.get_tree().create_timer(2.5)
	timer.timeout.connect(particles.queue_free)
