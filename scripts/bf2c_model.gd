extends RefCounted

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "BF2C1"
	var metal := _mat(Color(0.62, 0.64, 0.66), 0.85, 0.32)
	var fabric := _mat(Color(0.72, 0.72, 0.68), 0.05, 0.65)
	var dark := _mat(Color(0.15, 0.15, 0.17), 0.7, 0.4)
	var glass := _mat(Color(0.1, 0.15, 0.2), 0.9, 0.05)
	var navy := _mat(Color(0.08, 0.12, 0.25), 0.3, 0.5)
	var black := _mat(Color(0.05, 0.05, 0.05), 0.2, 0.5)
	var yellow := _mat(Color(0.85, 0.65, 0.1), 0.2, 0.5)

	var cowl := CylinderMesh.new()
	cowl.top_radius = 0.55
	cowl.bottom_radius = 0.55
	cowl.height = 1.3
	cowl.radial_segments = 20
	_add(root, cowl, metal, Vector3(0, 0, -2.55), Vector3(PI / 2, 0, 0))

	for i in 9:
		var a := TAU * float(i) / 9.0
		var head := BoxMesh.new()
		head.size = Vector3(0.16, 0.16, 0.25)
		_add(root, head, dark, Vector3(cos(a) * 0.42, sin(a) * 0.42, -3.12))

	var mid := BoxMesh.new()
	mid.size = Vector3(0.85, 0.95, 3.6)
	_add(root, mid, metal, Vector3(0, 0, 0))

	var rear := BoxMesh.new()
	rear.size = Vector3(0.45, 0.55, 2.2)
	_add(root, rear, metal, Vector3(0, 0.05, 2.7))

	var deck := BoxMesh.new()
	deck.size = Vector3(0.5, 0.35, 1.2)
	_add(root, deck, metal, Vector3(0, 0.55, 1.6))

	var cockpit := BoxMesh.new()
	cockpit.size = Vector3(0.5, 0.2, 0.7)
	_add(root, cockpit, black, Vector3(0, 0.45, 0.5))

	var windscreen := BoxMesh.new()
	windscreen.size = Vector3(0.55, 0.35, 0.05)
	_add(root, windscreen, glass, Vector3(0, 0.72, -0.05), Vector3(-0.35, 0, 0))

	var upper_wing := BoxMesh.new()
	upper_wing.size = Vector3(9.6, 0.14, 1.55)
	_add(root, upper_wing, fabric, Vector3(0, 0.85, -0.4))

	var lower_wing := BoxMesh.new()
	lower_wing.size = Vector3(9.2, 0.14, 1.35)
	_add(root, lower_wing, fabric, Vector3(0, -0.55, -0.1))

	for side in [-1.0, 1.0]:
		for z in [-0.85, 0.25]:
			var strut := CylinderMesh.new()
			strut.top_radius = 0.05
			strut.bottom_radius = 0.05
			strut.height = 1.4
			_add(root, strut, dark, Vector3(3.3 * side, 0.15, z))
		for z in [-0.6, 0.2]:
			var cabane := CylinderMesh.new()
			cabane.top_radius = 0.045
			cabane.bottom_radius = 0.045
			cabane.height = 1.4
			_add(root, cabane, dark, Vector3(0.55 * side, 0.15, z))
		var door := BoxMesh.new()
		door.size = Vector3(0.06, 0.5, 0.9)
		_add(root, door, metal, Vector3(0.48 * side, -0.35, 0.3))
		for i in 3:
			var stack := BoxMesh.new()
			stack.size = Vector3(0.12, 0.1, 0.22)
			_add(root, stack, dark, Vector3(0.5 * side, 0.1, -2.2 + 0.3 * i))

	_add_aileron(root, "AileronUL", Vector3(-3.2, 0.85, 0.375), fabric)
	_add_aileron(root, "AileronUR", Vector3(3.2, 0.85, 0.375), fabric)
	_add_aileron(root, "AileronLL", Vector3(-3.1, -0.55, 0.575), fabric)
	_add_aileron(root, "AileronLR", Vector3(3.1, -0.55, 0.575), fabric)

	var stab := BoxMesh.new()
	stab.size = Vector3(3.2, 0.1, 0.9)
	_add(root, stab, fabric, Vector3(0, 0.1, 3.4))

	var fin := BoxMesh.new()
	fin.size = Vector3(0.1, 1.1, 1.0)
	_add(root, fin, navy, Vector3(0, 0.65, 3.5))

	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.12, 0.18, 1.02)
	_add(root, stripe, fabric, Vector3(0, 0.95, 3.5))

	var elevator_pivot := Node3D.new()
	elevator_pivot.name = "Elevator"
	elevator_pivot.position = Vector3(0, 0.1, 3.85)
	root.add_child(elevator_pivot)
	var elevator := BoxMesh.new()
	elevator.size = Vector3(3.0, 0.08, 0.4)
	_add(elevator_pivot, elevator, fabric, Vector3(0, 0, 0.2))

	var rudder_pivot := Node3D.new()
	rudder_pivot.name = "Rudder"
	rudder_pivot.position = Vector3(0, 0.65, 4.0)
	root.add_child(rudder_pivot)
	var rudder := BoxMesh.new()
	rudder.size = Vector3(0.08, 1.0, 0.45)
	_add(rudder_pivot, rudder, navy, Vector3(0, 0, 0.225))

	var skid := BoxMesh.new()
	skid.size = Vector3(0.08, 0.3, 0.1)
	_add(root, skid, dark, Vector3(0, -0.35, 3.6))

	var prop := Node3D.new()
	prop.name = "Prop"
	prop.position = Vector3(0, 0, -3.35)
	root.add_child(prop)
	for angle in [0.0, PI / 2.0]:
		var blade_holder := Node3D.new()
		blade_holder.rotation = Vector3(0, 0, angle)
		prop.add_child(blade_holder)
		var blade := BoxMesh.new()
		blade.size = Vector3(0.16, 2.7, 0.05)
		_add(blade_holder, blade, black, Vector3.ZERO)
		for tip_side in [-1.0, 1.0]:
			var tip := BoxMesh.new()
			tip.size = Vector3(0.17, 0.25, 0.06)
			_add(blade_holder, tip, yellow, Vector3(0, 1.25 * tip_side, 0))
	var spinner := CylinderMesh.new()
	spinner.top_radius = 0.05
	spinner.bottom_radius = 0.22
	spinner.height = 0.35
	_add(prop, spinner, dark, Vector3(0, 0, -0.15), Vector3(-PI / 2, 0, 0))

	return root


static func _add_aileron(root: Node3D, node_name: String, pos: Vector3, mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = pos
	root.add_child(pivot)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.8, 0.12, 0.35)
	_add(pivot, mesh, mat, Vector3(0, 0, 0.175))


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
