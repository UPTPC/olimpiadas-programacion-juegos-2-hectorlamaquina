class_name RoomVisuals
extends Node3D
## Genera materiales PBR procedurales (NoiseTexture2D + Normal Maps) y detalles 3D
## para dar acabado realista a la habitacion sin usar assets externos.


func _ready() -> void:
	var room: Node3D = get_parent()
	if room == null:
		return

	var mat_wood_dark := _make_textured_pbr(
		"res://assets/textures/dark_wooden_planks", Color(0.75, 0.65, 0.58), 0.0, Vector3(0.55, 0.55, 0.55), 1.15
	)
	var mat_floor_wood := _make_textured_pbr(
		"res://assets/textures/dark_wooden_planks", Color(0.58, 0.50, 0.45), 0.0, Vector3(0.38, 0.38, 0.38), 1.35
	)
	var mat_wall_plaster := _make_textured_pbr(
		"res://assets/textures/concrete_wall_005", Color(0.52, 0.50, 0.52), 0.0, Vector3(0.45, 0.45, 0.45), 1.25
	)
	var mat_felt := _make_pbr_material(
		Color(0.06, 0.11, 0.08), 0.96, 0.0, 128, FastNoiseLite.TYPE_SIMPLEX, 0.25, Vector3.ONE, 0.7
	)
	var mat_metal := _make_textured_pbr(
		"res://assets/textures/rust_coarse_01", Color(0.65, 0.64, 0.66), 0.72, Vector3(1.2, 1.2, 1.2), 1.0
	)
	var mat_brass := _make_pbr_material(
		Color(0.55, 0.42, 0.18), 0.35, 0.88, 64, FastNoiseLite.TYPE_SIMPLEX, 0.1, Vector3.ONE, 0.4
	)

	_apply_to_csg(room, "Floor", mat_floor_wood)
	_apply_to_csg(room, "Ceiling", mat_wall_plaster)
	for w in ["WallNorth", "WallSouth", "WallSouthLeft", "WallSouthRight", "WallSouthTop", "WallWest", "WallEast"]:
		_apply_to_csg(room, w, mat_wall_plaster)

	var table := room.get_node_or_null("Table")
	if table:
		for part in ["TableTop", "TableLeg1", "TableLeg2", "TableLeg3", "TableLeg4"]:
			_apply_to_csg(table, part, mat_wood_dark)
		_build_table_details(table, mat_felt, mat_brass)

	_build_architecture_trim(room, mat_wood_dark, mat_wall_plaster)
	_build_lamp_details(room, mat_metal)
	_build_door_details(room, mat_wood_dark, mat_brass, mat_metal)
	_build_fusebox_details(room, mat_metal)
	_build_drawer_and_recorder_details(room, mat_wood_dark, mat_brass, mat_metal)


func _make_textured_pbr(
	folder_path: String,
	tint: Color,
	metallic_val: float,
	scale_vec: Vector3,
	normal_strength: float
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = load(folder_path + "/Diffuse.jpg") as Texture2D
	mat.normal_enabled = true
	mat.normal_texture = load(folder_path + "/nor_gl.jpg") as Texture2D
	mat.normal_scale = normal_strength
	mat.roughness_texture = load(folder_path + "/Rough.jpg") as Texture2D
	mat.roughness = 1.0
	mat.metallic = metallic_val
	mat.uv1_scale = scale_vec
	mat.uv1_triplanar = true
	return mat


func _make_pbr_material(
	base_col: Color,
	roughness_val: float,
	metallic_val: float,
	tex_size: int,
	noise_type: FastNoiseLite.NoiseType,
	freq: float,
	scale_vec: Vector3,
	normal_strength: float
) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = noise_type
	noise.frequency = freq
	noise.fractal_octaves = 4
	noise.seed = randi()

	var albedo_tex := NoiseTexture2D.new()
	albedo_tex.width = tex_size
	albedo_tex.height = tex_size
	albedo_tex.seamless = true
	albedo_tex.noise = noise
	var grad := Gradient.new()
	grad.set_color(0, base_col.darkened(0.38))
	grad.set_color(1, base_col.lightened(0.18))
	albedo_tex.color_ramp = grad

	var normal_tex := NoiseTexture2D.new()
	normal_tex.width = tex_size
	normal_tex.height = tex_size
	normal_tex.seamless = true
	normal_tex.as_normal_map = true
	normal_tex.bump_strength = normal_strength * 6.0
	normal_tex.noise = noise

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = albedo_tex
	mat.normal_enabled = true
	mat.normal_texture = normal_tex
	mat.normal_scale = normal_strength
	mat.roughness = roughness_val
	mat.metallic = metallic_val
	mat.uv1_scale = scale_vec
	mat.uv1_triplanar = true
	return mat


func _apply_to_csg(parent: Node, node_name: String, mat: Material) -> void:
	var node := parent.get_node_or_null(node_name) as CSGPrimitive3D
	if node:
		node.material = mat


func _build_table_details(table: Node, mat_felt: Material, mat_brass: Material) -> void:
	# Tapete de fieltro oscuro en el centro de la mesa
	var mat_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.18, 0.012, 0.72)
	mat_mesh.mesh = box
	mat_mesh.material_override = mat_felt
	mat_mesh.position = Vector3(0.0, 0.835, 0.02)
	table.add_child(mat_mesh)

	# Candelabro simple de laton + vela de cera + llama emisiva (sin estorbar la mesa)
	var holder := MeshInstance3D.new()
	var holder_cyl := CylinderMesh.new()
	holder_cyl.top_radius = 0.048
	holder_cyl.bottom_radius = 0.068
	holder_cyl.height = 0.022
	holder.mesh = holder_cyl
	holder.material_override = mat_brass
	holder.position = Vector3(-0.66, 0.841, -0.26)
	table.add_child(holder)

	var wax := MeshInstance3D.new()
	var wax_cyl := CylinderMesh.new()
	wax_cyl.top_radius = 0.022
	wax_cyl.bottom_radius = 0.026
	wax_cyl.height = 0.11
	wax.mesh = wax_cyl
	var wax_mat := StandardMaterial3D.new()
	wax_mat.albedo_color = Color(0.84, 0.78, 0.65)
	wax_mat.roughness = 0.65
	wax.material_override = wax_mat
	wax.position = Vector3(-0.66, 0.905, -0.26)
	table.add_child(wax)

	var flame := MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.011
	flame_mesh.height = 0.032
	flame.mesh = flame_mesh
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.75, 0.25)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.55, 0.12)
	flame_mat.emission_energy_multiplier = 4.5
	flame.material_override = flame_mat
	flame.position = Vector3(-0.66, 0.975, -0.26)
	table.add_child(flame)


func _build_architecture_trim(room: Node, mat_wood: Material, mat_wall: Material) -> void:
	# Zocalos de madera en las 4 paredes + pilares en esquinas + vigas en techo
	var baseboards: Array[Array] = [
		[Vector3(0, 0.07, -3.88), Vector3(7.8, 0.14, 0.04)],
		[Vector3(0, 0.07, 3.88), Vector3(7.8, 0.14, 0.04)],
		[Vector3(-3.88, 0.07, 0), Vector3(0.04, 0.14, 7.8)],
		[Vector3(3.88, 0.07, 0), Vector3(0.04, 0.14, 7.8)],
	]
	for b in baseboards:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = b[1]
		m.mesh = box
		m.material_override = mat_wood
		m.position = b[0]
		add_child(m)

	var corners: Array[Vector3] = [
		Vector3(-3.82, 1.6, -3.82),
		Vector3(3.82, 1.6, -3.82),
		Vector3(-3.82, 1.6, 3.82),
		Vector3(3.82, 1.6, 3.82),
	]
	for c_pos in corners:
		var p := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.22, 3.2, 0.22)
		p.mesh = box
		p.material_override = mat_wall
		p.position = c_pos
		add_child(p)

	for z_beam in [-2.2, 0.0, 2.2]:
		var beam := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(7.8, 0.18, 0.22)
		beam.mesh = box
		beam.material_override = mat_wood
		beam.position = Vector3(0.0, 3.12, z_beam)
		add_child(beam)


func _build_lamp_details(room: Node, mat_metal: Material) -> void:
	var lamp := room.get_node_or_null("OverheadLamp")
	if lamp == null:
		return

	var lamp_scene := load("res://assets/models/exterior/modern_ceiling_lamp_01/modern_ceiling_lamp_01.gltf") as PackedScene
	if lamp_scene:
		var model := lamp_scene.instantiate() as Node3D
		model.position = Vector3(0, 0.45, 0)
		model.scale = Vector3.ONE * 0.85
		lamp.add_child(model)
		return

	var cord := MeshInstance3D.new()
	var cord_cyl := CylinderMesh.new()
	cord_cyl.top_radius = 0.012
	cord_cyl.bottom_radius = 0.012
	cord_cyl.height = 0.65
	cord.mesh = cord_cyl
	cord.material_override = mat_metal
	cord.position = Vector3(0, 0.32, 0)
	lamp.add_child(cord)

	var shade := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.24
	cone.height = 0.16
	shade.mesh = cone
	shade.material_override = mat_metal
	shade.position = Vector3(0, 0.04, 0)
	lamp.add_child(shade)

	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.042
	sphere.height = 0.084
	bulb.mesh = sphere
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.92, 0.75)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.85, 0.58)
	bulb_mat.emission_energy_multiplier = 3.5
	bulb.material_override = bulb_mat
	bulb.position = Vector3(0, -0.02, 0)
	lamp.add_child(bulb)


func _build_door_details(room: Node, mat_wood: Material, mat_brass: Material, mat_metal: Material) -> void:
	var door_pivot := room.get_node_or_null("DoorPivot")
	if door_pivot:
		var pivot_mesh := door_pivot.get_node_or_null("DoorMesh") as MeshInstance3D
		if pivot_mesh:
			pivot_mesh.set_surface_override_material(0, mat_wood)
	var door := room.get_node_or_null("LockedDoor")
	if door == null:
		return
	var door_mesh := door.get_node_or_null("DoorMesh") as MeshInstance3D
	if door_mesh:
		door_mesh.set_surface_override_material(0, mat_wood)

	# Marco de puerta
	var frame_parts: Array[Array] = [
		[Vector3(-0.64, 0, 0), Vector3(0.09, 2.32, 0.20)],
		[Vector3(0.64, 0, 0), Vector3(0.09, 2.32, 0.20)],
		[Vector3(0, 1.15, 0), Vector3(1.37, 0.09, 0.20)],
	]
	for fp in frame_parts:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = fp[1]
		m.mesh = b
		m.material_override = mat_wood
		m.position = fp[0]
		door.add_child(m)

	# Pomo de laton y cerrojo metalico
	var knob := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.042
	s.height = 0.084
	knob.mesh = s
	knob.material_override = mat_brass
	knob.position = Vector3(0.45, -0.08, -0.10)
	door.add_child(knob)

	var deadbolt := MeshInstance3D.new()
	var db := BoxMesh.new()
	db.size = Vector3(0.18, 0.05, 0.04)
	deadbolt.mesh = db
	deadbolt.material_override = mat_metal
	deadbolt.position = Vector3(0.44, 0.12, -0.08)
	door.add_child(deadbolt)


func _build_fusebox_details(room: Node, mat_metal: Material) -> void:
	var fb := room.get_node_or_null("FuseBox")
	if fb == null:
		return
	var box_mesh := fb.get_node_or_null("BoxMesh") as MeshInstance3D
	if box_mesh:
		box_mesh.set_surface_override_material(0, mat_metal)

	for i in range(3):
		var sw := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.04, 0.06, 0.05)
		sw.mesh = b
		sw.material_override = mat_metal
		sw.position = Vector3(0.10, -0.08, -0.12 + float(i) * 0.12)
		fb.add_child(sw)


func _build_drawer_and_recorder_details(room: Node, mat_wood: Material, mat_brass: Material, mat_metal: Material) -> void:
	var drawer := room.get_node_or_null("StorageDrawer")
	if drawer:
		var dm := drawer.get_node_or_null("DrawerMesh") as MeshInstance3D
		if dm:
			dm.set_surface_override_material(0, mat_wood)
		for i in range(3):
			var handle := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.03, 0.025, 0.18)
			handle.mesh = b
			handle.material_override = mat_brass
			handle.position = Vector3(-0.29, -0.26 + float(i) * 0.26, 0.0)
			drawer.add_child(handle)

	var rec := room.get_node_or_null("TapeRecorder")
	if rec:
		var rm := rec.get_node_or_null("RecorderMesh") as MeshInstance3D
		if rm:
			rm.set_surface_override_material(0, mat_metal)
		for z_reel in [-0.05, 0.05]:
			var reel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.032
			cyl.bottom_radius = 0.032
			cyl.height = 0.015
			reel.mesh = cyl
			reel.material_override = mat_brass
			reel.position = Vector3(0.0, 0.065, z_reel)
			rec.add_child(reel)

		var rec_led := MeshInstance3D.new()
		var led_s := SphereMesh.new()
		led_s.radius = 0.01
		led_s.height = 0.02
		rec_led.mesh = led_s
		var led_mat := StandardMaterial3D.new()
		led_mat.albedo_color = Color(0.95, 0.15, 0.15)
		led_mat.emission_enabled = true
		led_mat.emission = Color(1.0, 0.12, 0.12)
		led_mat.emission_energy_multiplier = 3.0
		rec_led.material_override = led_mat
		rec_led.position = Vector3(-0.11, 0.065, 0.06)
		rec.add_child(rec_led)


func _upgrade_entity_visuals(room: Node, mat_entity: Material) -> void:
	var entity := room.get_node_or_null("Entity")
	if entity == null:
		return
	for part in ["Torso", "Head"]:
		_apply_to_csg(entity, part, mat_entity)

	# Hombros caidos / manto oscuro para romper la silueta de caja
	for side in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.14
		cap.height = 0.85
		shoulder.mesh = cap
		shoulder.material_override = mat_entity
		shoulder.position = Vector3(side * 0.34, 0.08, 0.0)
		shoulder.rotation.z = side * 0.14
		entity.add_child(shoulder)

	# Cuello alargado
	var neck := MeshInstance3D.new()
	var nc := CylinderMesh.new()
	nc.top_radius = 0.09
	nc.bottom_radius = 0.13
	nc.height = 0.28
	neck.mesh = nc
	neck.material_override = mat_entity
	neck.position = Vector3(0, 0.48, 0)
	entity.add_child(neck)

	# Cuencas oculares oscuras y pupilas pequenas e inquietantes
	for eye_name in ["EyeLeft", "EyeRight"]:
		var eye := entity.get_node_or_null(eye_name) as CSGSphere3D
		if eye:
			eye.radius = 0.014
			var socket := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.042
			sm.height = 0.084
			socket.mesh = sm
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.0, 0.0, 0.0)
			smat.roughness = 1.0
			socket.material_override = smat
			socket.position = eye.position + Vector3(0, 0, -0.02)
			entity.add_child(socket)
