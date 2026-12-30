extends RefCounted

const MT = preload("res://scripts/mesh_tools.gd")
const Textures = preload("res://scripts/textures.gd")


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "BF2C1"
	var metal := _mat(Color(0.62, 0.64, 0.66), 0.85, 0.32)
	var fabric := _mat(Color(0.68, 0.69, 0.64), 0.05, 0.6)
	var dark := _mat(Color(0.15, 0.15, 0.17), 0.7, 0.4)
	var glass := _mat(Color(0.1, 0.15, 0.2), 0.9, 0.05)
	var black := _mat(Color(0.05, 0.05, 0.05), 0.2, 0.5)
	var yellow := _mat(Color(0.85, 0.65, 0.1), 0.2, 0.5)
	var gauge := _mat(Color(0.1, 0.2, 0.1), 0.0, 0.4)
	gauge.emission_enabled = true
	gauge.emission = Color(0.3, 0.8, 0.3)
	gauge.emission_energy_multiplier = 0.6
	metal.albedo_texture = Textures.panel_texture(Color(0.62, 0.64, 0.66), Color(0.35, 0.36, 0.38))
	metal.uv1_scale = Vector3(2, 6, 1)
	fabric.albedo_texture = Textures.panel_texture(Color(0.68, 0.69, 0.64), Color(0.4, 0.41, 0.38))
	fabric.uv1_scale = Vector3(2, 8, 1)

	var fus_profile := MT.ellipse_profile(20, 0.8)
	var fus_sections: Array = []
	for s in [
		[-3.25, 0.28, 0.30, 0.0], [-3.05, 0.50, 0.53, 0.0], [-2.5, 0.55, 0.58, 0.0],
		[-1.8, 0.48, 0.52, 0.0], [-0.8, 0.46, 0.50, 0.02], [0.4, 0.44, 0.48, 0.03],
		[1.4, 0.34, 0.38, 0.05], [2.4, 0.24, 0.30, 0.08], [3.4, 0.13, 0.20, 0.12],
		[4.0, 0.05, 0.09, 0.14],
	]:
		fus_sections.append({
			"center": Vector3(0, s[3], s[0]),
			"ax": Vector3(s[1], 0, 0),
			"ay": Vector3(0, s[2], 0),
			"profile": fus_profile,
		})
	_mesh_node(root, MT.loft(fus_sections), metal).name = "Fuselage"

	var engine := Node3D.new()
	engine.name = "Engine"
	root.add_child(engine)
	var cowl_lip := TorusMesh.new()
	cowl_lip.inner_radius = 0.38
	cowl_lip.outer_radius = 0.52
	cowl_lip.rings = 24
	cowl_lip.ring_segments = 12
	_mesh_node(engine, cowl_lip, dark, Vector3(0, 0, -3.18), Vector3(PI / 2, 0, 0))
	for i in 9:
		var a := TAU * float(i) / 9.0
		var head := CylinderMesh.new()
		head.top_radius = 0.06
		head.bottom_radius = 0.06
		head.height = 0.16
		_mesh_node(engine, head, dark, Vector3(cos(a) * 0.34, sin(a) * 0.34, -3.28), Vector3(PI / 2, 0, 0))

	var upper_profile := MT.airfoil(0.035, 0.4, 0.14, 12)
	var lower_profile := MT.airfoil(0.02, 0.2, 0.12, 12)
	var sym_profile := MT.airfoil(0.0, 0.0, 0.10, 10)
	var strut_profile := MT.airfoil(0.0, 0.0, 0.25, 6)

	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "WingL" if side < 0.0 else "WingR"
		root.add_child(wing)
		_mesh_node(wing, MT.loft(_wing_half_sections(9.6, 1.6, 1.1, 0.85, -1.3, upper_profile, side)), fabric)
		_mesh_node(wing, MT.loft(_wing_half_sections(9.2, 1.5, 1.0, -0.55, -0.9, lower_profile, side)), fabric)
		for z in [-0.75, -0.2]:
			_strut(wing, 3.3 * side, z, strut_profile, dark)
		var suffix := "L" if side < 0.0 else "R"
		_aileron(wing, "AileronU" + suffix, Vector3(3.2 * side, 0.85, -0.03), 1.8, 0.35, upper_profile, fabric)
		_aileron(wing, "AileronL" + suffix, Vector3(3.1 * side, -0.55, 0.26), 1.7, 0.32, lower_profile, fabric)
		for z in [-0.9, -0.3]:
			_strut(root, 0.55 * side, z, strut_profile, dark)
		var door := BoxMesh.new()
		door.size = Vector3(0.04, 0.42, 0.75)
		_mesh_node(root, door, metal, Vector3(0.45 * side, -0.28, 0.4))
		for i in 3:
			var stack := BoxMesh.new()
			stack.size = Vector3(0.1, 0.08, 0.2)
			_mesh_node(engine, stack, dark, Vector3(0.47 * side, 0.05, -2.0 + 0.28 * i))

	_mesh_node(root, MT.loft(_wing_sections(3.2, 0.9, 0.5, 0.15, 2.9, sym_profile)), fabric).name = "Stabilizer"

	var elevator_pivot := Node3D.new()
	elevator_pivot.name = "Elevator"
	elevator_pivot.position = Vector3(0, 0.15, 3.8)
	root.get_node("Stabilizer").add_child(elevator_pivot)
	var elev_sections: Array = []
	for f in [-1.0, -0.9, 0.0, 0.9, 1.0]:
		var af := absf(f)
		var c := 0.35 * (1.0 - 0.3 * af)
		if af > 0.9:
			c *= 0.3
		elev_sections.append({
			"center": Vector3(f * 1.5, 0, 0),
			"ax": Vector3(0, 0, c),
			"ay": Vector3(0, c, 0),
			"profile": sym_profile,
		})
	_mesh_node(elevator_pivot, MT.loft(elev_sections), fabric)

	var fin_profile := MT.airfoil(0.0, 0.0, 0.10, 8)
	var fin_sections: Array = []
	for s in [[0.15, 2.85, 1.15], [0.5, 2.9, 1.15], [1.0, 3.05, 0.95], [1.35, 3.25, 0.65], [1.5, 3.4, 0.12]]:
		fin_sections.append({
			"center": Vector3(0, s[0], s[1]),
			"ax": Vector3(0, 0, s[2]),
			"ay": Vector3(s[2], 0, 0),
			"profile": fin_profile,
		})
	_mesh_node(root, MT.loft(fin_sections), fabric).name = "Fin"

	var rudder_pivot := Node3D.new()
	rudder_pivot.name = "Rudder"
	rudder_pivot.position = Vector3(0, 0, 3.95)
	root.get_node("Fin").add_child(rudder_pivot)
	var rud_sections: Array = []
	for s in [[0.15, 0.0, 0.35], [0.5, 0.05, 0.35], [1.0, 0.0, 0.3], [1.35, -0.1, 0.22], [1.45, -0.45, 0.08]]:
		rud_sections.append({
			"center": Vector3(0, s[0], s[1]),
			"ax": Vector3(0, 0, s[2]),
			"ay": Vector3(s[2], 0, 0),
			"profile": fin_profile,
		})
	_mesh_node(rudder_pivot, MT.loft(rud_sections), fabric)

	var cockpit := CylinderMesh.new()
	cockpit.top_radius = 0.28
	cockpit.bottom_radius = 0.28
	cockpit.height = 0.05
	var cockpit_mi := _mesh_node(root, cockpit, black, Vector3(0, 0.44, 0.45))
	cockpit_mi.scale = Vector3(1, 1, 1.5)

	var windscreen := BoxMesh.new()
	windscreen.size = Vector3(0.5, 0.28, 0.04)
	_mesh_node(root, windscreen, glass, Vector3(0, 0.66, -0.02), Vector3(-0.35, 0, 0))

	var headrest := SphereMesh.new()
	headrest.radius = 0.22
	headrest.height = 0.44
	var headrest_mi := _mesh_node(root, headrest, metal, Vector3(0, 0.5, 1.15))
	headrest_mi.scale = Vector3(1, 0.8, 1.6)

	var seat := BoxMesh.new()
	seat.size = Vector3(0.35, 0.4, 0.35)
	_mesh_node(root, seat, black, Vector3(0, 0.3, 0.6))
	var panel := BoxMesh.new()
	panel.size = Vector3(0.4, 0.25, 0.08)
	_mesh_node(root, panel, black, Vector3(0, 0.5, 0.1))
	for gx in [-0.12, 0.0, 0.12]:
		var dial := CylinderMesh.new()
		dial.top_radius = 0.05
		dial.bottom_radius = 0.05
		dial.height = 0.02
		_mesh_node(root, dial, gauge, Vector3(gx, 0.52, 0.055), Vector3(PI / 2, 0, 0))

	var pitot := CylinderMesh.new()
	pitot.top_radius = 0.02
	pitot.bottom_radius = 0.02
	pitot.height = 0.6
	_mesh_node(root, pitot, dark, Vector3(-3.5, -0.55, -1.2), Vector3(PI / 2, 0, 0))

	var antenna := BoxMesh.new()
	antenna.size = Vector3(0.03, 0.5, 0.03)
	_mesh_node(root, antenna, dark, Vector3(0, 0.8, 1.7))

	var skid := BoxMesh.new()
	skid.size = Vector3(0.06, 0.25, 0.08)
	_mesh_node(root, skid, dark, Vector3(0, -0.15, 3.85))

	var prop := Node3D.new()
	prop.name = "Prop"
	prop.position = Vector3(0, 0, -3.4)
	engine.add_child(prop)
	for angle in [0.0, PI / 2.0]:
		var holder := Node3D.new()
		holder.rotation = Vector3(0, 0, angle)
		prop.add_child(holder)
		var blade_sections: Array = []
		for s in [[0.12, 0.10], [0.35, 0.19], [0.75, 0.22], [1.1, 0.18], [1.28, 0.11], [1.36, 0.03]]:
			blade_sections.append({
				"center": Vector3(0, s[0], 0),
				"ax": Vector3(s[1], 0, 0),
				"ay": Vector3(0, 0, s[1]),
				"profile": sym_profile,
			})
		_mesh_node(holder, MT.loft(blade_sections), black)
		var tip := BoxMesh.new()
		tip.size = Vector3(0.09, 0.16, 0.03)
		_mesh_node(holder, tip, yellow, Vector3(0, 1.24, 0))
	var spinner := CylinderMesh.new()
	spinner.top_radius = 0.04
	spinner.bottom_radius = 0.2
	spinner.height = 0.32
	_mesh_node(prop, spinner, dark, Vector3(0, 0, -0.16), Vector3(-PI / 2, 0, 0))

	return root


static func _wing_half_sections(span: float, root_chord: float, tip_chord: float, y: float, z_le: float, profile: PackedVector2Array, side: float) -> Array:
	var sections: Array = []
	for f in [0.0, 0.6, 0.9, 0.98, 1.0]:
		var chord := lerpf(root_chord, tip_chord, f)
		if f > 0.9:
			chord *= lerpf(1.0, 0.08, (f - 0.9) / 0.1)
		sections.append({
			"center": Vector3(side * f * span * 0.5, y, z_le),
			"ax": Vector3(0, 0, chord),
			"ay": Vector3(0, chord, 0),
			"profile": profile,
		})
	return sections


static func _wing_sections(span: float, root_chord: float, tip_chord: float, y: float, z_le: float, profile: PackedVector2Array) -> Array:
	var sections: Array = []
	for f in [-1.0, -0.98, -0.9, -0.6, 0.0, 0.6, 0.9, 0.98, 1.0]:
		var af := absf(f)
		var chord := lerpf(root_chord, tip_chord, af)
		if af > 0.9:
			chord *= lerpf(1.0, 0.08, (af - 0.9) / 0.1)
		sections.append({
			"center": Vector3(f * span * 0.5, y, z_le),
			"ax": Vector3(0, 0, chord),
			"ay": Vector3(0, chord, 0),
			"profile": profile,
		})
	return sections


static func _aileron(root: Node3D, node_name: String, pos: Vector3, span: float, chord: float, profile: PackedVector2Array, mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = pos
	root.add_child(pivot)
	var sections: Array = []
	for f in [-1.0, -0.9, 0.0, 0.9, 1.0]:
		var af := absf(f)
		var c := chord * (1.0 - 0.3 * af)
		if af > 0.9:
			c *= 0.3
		sections.append({
			"center": Vector3(f * span * 0.5, 0, 0),
			"ax": Vector3(0, 0, c),
			"ay": Vector3(0, c, 0),
			"profile": profile,
		})
	_mesh_node(pivot, MT.loft(sections), mat)


static func _strut(root: Node3D, x: float, z: float, profile: PackedVector2Array, mat: Material) -> void:
	var sections: Array = []
	for y in [-0.55, 0.85]:
		sections.append({
			"center": Vector3(x, y, z),
			"ax": Vector3(0, 0, 0.28),
			"ay": Vector3(0.28, 0, 0),
			"profile": profile,
		})
	_mesh_node(root, MT.loft(sections), mat)


static func _mesh_node(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
