class_name DanceCabinet
extends Node3D

# Konami two-player service dimensions, metres. Small trim pieces are modeled by eye.
const WIDTH := 1.210
const HEIGHT := 2.252
const DEPTH := 0.730
const PAD_WIDTH := 0.890
const STAGE_DEPTH := 1.080
const STAGE_TOP := 0.174
const STAGE_Z := 1.035
const P1_X := -PAD_WIDTH / 2.0
const CRT_TILT_DEGREES := -8.0
const CRT_HOUSING_WIDTH := 0.806
const CRT_VISIBLE_SIZE := Vector2(0.602, 0.4515)
const MARQUEE_WIDTH := 0.701
const LAMPS := {
	"marquee_left": [["halogen 1"], ["body left high", "body left low"]],
	"marquee_right": [["halogen 2"], ["body right high", "body right low"]],
	"neon_top": [["neon top"]],
	"neon_woofer": [["neon woofer"], ["speaker"]],
	"left_high": [["body left high"]],
	"left_low": [["body left low"]],
	"right_high": [["body right high"]],
	"right_low": [["body right low"]],
	"start1": [["lamp0"], ["start lamp"]],
	"start2": [["lamp1"]]
}

var show_lamps := {}
var lamp_effects := {}
var halo_shader := preload("res://LampHalo.gdshader")
var crt_mount: Node3D
var screen_material: ShaderMaterial
var marquee_material: ShaderMaterial
var printed_finishes := {}
var screen_texture: ImageTexture
var status: Label3D
var buttons := {}
var steel := finish(preload("res://BrushedSteel.gdshader"))
var grille := finish(preload("res://SpeakerGrille.gdshader"))
var fastener := material(Color("#a7b1b9"), 0.57)
var gasket := material(Color("#111318"), 0.05)
var charcoal := material(Color("#171923"), 0.34)
var blue := material(Color("#172b47"), 0.28)
var rubber := material(Color("#202532"), 0.0)

static func material(tint: Color, metal: float = 0.0) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = tint
	surface.metallic = metal
	surface.roughness = 0.53
	return surface

static func finish(shader: Shader) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = shader
	return surface

func mesh(shape: Mesh, at: Vector3, surface: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = surface
	node.position = at
	add_child(node)
	return node

func box(size: Vector3, at: Vector3, surface: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(shape, at, surface)

func label(value: String, at: Vector3, points: int, pixel: float = 0.001) -> Label3D:
	var node := Label3D.new()
	node.text = value
	node.font_size = points
	node.pixel_size = pixel
	node.outline_size = 3
	node.position = at
	add_child(node)
	return node

func print_decal(name: String, size: Vector2, at: Vector3, yaw := 0.0) -> ShaderMaterial:
	if not printed_finishes.has(name):
		var picture := Image.new()
		var source := FileAccess.get_file_as_string("res://%s.svg" % name)
		if picture.load_svg_from_string(source) != OK:
			push_error("Could not load cabinet decal " + name)
			return null
		picture.generate_mipmaps()
		var surface := finish(preload("res://Decal.gdshader"))
		surface.set_shader_parameter("artwork", ImageTexture.create_from_image(picture))
		printed_finishes[name] = surface
	var quad := QuadMesh.new()
	quad.size = size
	var card := mesh(quad, at, printed_finishes[name])
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.rotation.y = yaw
	return printed_finishes[name]

func lamp(id: String, tint: Color) -> StandardMaterial3D:
	var surface := material(tint.darkened(0.86))
	surface.roughness = 0.32
	surface.emission = tint.lerp(Color.WHITE, 0.14)
	surface.emission_energy_multiplier = 2.55
	show_lamps[id] = surface
	return surface

func add_lamp_effect(id: String, at: Vector3, size: Vector2, floor_lamp := false, ring_lamp := false) -> void:
	var surface: StandardMaterial3D = show_lamps[id]
	var halo := QuadMesh.new()
	halo.size = size * (Vector2(1.85, 1.85) if ring_lamp else Vector2(1.68, 1.95))
	var halo_material := ShaderMaterial.new()
	halo_material.shader = halo_shader
	halo_material.set_shader_parameter("tint", surface.emission)
	halo_material.set_shader_parameter("ring_fixture", ring_lamp)
	halo_material.set_shader_parameter("strength", 0.18 if floor_lamp else 0.26)
	var haze := mesh(halo, at, halo_material)
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if floor_lamp:
		haze.rotation.x = -PI / 2.0
	haze.hide()

	var spill := OmniLight3D.new()
	spill.position = at + (Vector3.UP if floor_lamp else Vector3.BACK) * (0.068 if floor_lamp else 0.10)
	spill.light_color = surface.emission
	spill.light_energy = 0.52 if floor_lamp else 0.64
	spill.omni_range = 0.46 if floor_lamp else clampf(size.x + 0.31, 0.32, 0.85)
	spill.omni_attenuation = 1.8
	spill.hide()
	add_child(spill)
	if not lamp_effects.has(id):
		lamp_effects[id] = []
	lamp_effects[id].append_array([haze, spill])

func lamp_box(id: String, tint: Color, size: Vector3, at: Vector3) -> void:
	box(size, at, lamp(id, tint))
	add_lamp_effect(id, at + Vector3.BACK * (size.z * 0.5 + 0.004), Vector2(size.x, size.y))

func tube(from: Vector3, to: Vector3, radius: float, surface: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = from.distance_to(to)
	var node := mesh(shape, (from + to) / 2.0, surface)
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())

func control(title: String, action: int, at: Vector3, surface: Material) -> void:
	box(Vector3(0.105, 0.075, 0.021), at - Vector3.BACK * 0.008, gasket)
	box(Vector3(0.095, 0.065, 0.035), at, surface)
	label(title, at + Vector3(0, 0, 0.021), 25)
	if action < 0:
		return
	var area := Area3D.new()
	area.collision_layer = 2
	area.collision_mask = 0
	area.set_meta("action", action)
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(0.105, 0.079, 0.04)
	shape.shape = volume
	area.position = at
	add_child(area)
	area.add_child(shape)
	buttons[action] = area

func build() -> void:
	build_base()
	build_crt()
	build_marquee()
	for player in [1, 2]:
		build_stage(player)

func build_base() -> void:
	box(Vector3(WIDTH, 0.75, DEPTH), Vector3(0, 0.405, -DEPTH * 0.5), charcoal)
	box(Vector3(WIDTH - 0.035, 0.057, DEPTH - 0.025), Vector3(0, 0.029, -0.36), gasket)
	for side in [-1, 1]:
		var x: float = side * 0.395
		box(Vector3(0.407, 0.647, 0.070), Vector3(x, 0.415, 0.009), gasket)
		box(Vector3(0.386, 0.594, 0.043), Vector3(x, 0.416, 0.041), steel)
		box(Vector3(0.363, 0.551, 0.012), Vector3(x, 0.426, 0.066), blue)
		box(Vector3(0.410, 0.029, 0.082), Vector3(x, 0.721, 0.021), steel)
		print_decal("SideStripe", Vector2(0.57, 0.61),
			Vector3(side * (WIDTH * 0.5 + 0.0015), 0.403, -0.365), side * PI * 0.5)
		build_woofer(x)
		speaker_disc(Vector3(x, 0.627, 0.077), 0.061)
	box(Vector3(0.368, 0.753, 0.074), Vector3(0, 0.427, 0.039), charcoal)
	box(Vector3(0.275, 0.365, 0.034), Vector3(0, 0.555, 0.076), steel)
	box(Vector3(0.247, 0.339, 0.028), Vector3(0, 0.555, 0.090), gasket)
	box(Vector3(0.247, 0.181, 0.019), Vector3(0, 0.248, 0.087), gasket)
	box(Vector3(0.017, 0.017, 0.012), Vector3(0.089, 0.240, 0.098), steel)
	box(Vector3(0.076, 0.010, 0.018), Vector3(0, 0.525, 0.103), steel)
	box(Vector3(0.053, 0.004, 0.015), Vector3(0, 0.525, 0.108), rubber)
	box(Vector3(0.067, 0.046, 0.019), Vector3(0, 0.473, 0.103), charcoal)
	print_decal("CoinNotice", Vector2(0.116, 0.062), Vector3(0, 0.682, 0.105))
	control("COIN", 4, Vector3(0, 0.604, 0.107), material(Color("#9d452a")))

func build_woofer(x: float) -> void:
	var center := Vector3(x, 0.369, 0.083)
	speaker_disc(center, 0.313)
	var woofer := TorusMesh.new()
	woofer.inner_radius = 0.153
	woofer.outer_radius = 0.177
	var diffuser: StandardMaterial3D = show_lamps.get("neon_woofer")
	if diffuser == null:
		diffuser = lamp("neon_woofer", Color("#ff596c"))
	var ring := mesh(woofer, center + Vector3.BACK * 0.018, diffuser)
	ring.rotation.x = PI * 0.5
	add_lamp_effect("neon_woofer", ring.position + Vector3.BACK * 0.017,
		Vector2(0.354, 0.354), false, true)

func speaker_disc(center: Vector3, diameter: float) -> void:
	var cup := CylinderMesh.new()
	cup.top_radius = diameter * 0.55
	cup.bottom_radius = cup.top_radius
	cup.height = 0.023
	mesh(cup, center, gasket).rotation.x = PI * 0.5
	var perforations := QuadMesh.new()
	perforations.size = Vector2.ONE * diameter
	mesh(perforations, center + Vector3.BACK * 0.013, grille)

func build_crt() -> void:
	box(Vector3(CRT_HOUSING_WIDTH, 0.866, DEPTH - 0.09), Vector3(0, 1.237, -0.302), charcoal)
	box(Vector3(0.731, 0.038, 0.54), Vector3(0, 1.665, -0.308), steel)
	crt_mount = Node3D.new()
	crt_mount.position = Vector3(0, 1.342, 0.056)
	add_child(crt_mount)

	var shell := box(Vector3(0.758, 0.635, 0.071), Vector3(0, 0, -0.062), gasket)
	shell.reparent(crt_mount, false)
	var opening := Vector2(0.741, 0.614)
	var face := CRT_VISIBLE_SIZE + Vector2(0.010, 0.010)
	var well := SurfaceTool.new()
	well.begin(Mesh.PRIMITIVE_TRIANGLES)
	for edge in range(4):
		var corners := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
		var a: Vector2 = corners[edge]
		var b: Vector2 = corners[(edge + 1) % 4]
		var near_a := Vector3(a.x * opening.x * 0.5, a.y * opening.y * 0.5, 0.074)
		var near_b := Vector3(b.x * opening.x * 0.5, b.y * opening.y * 0.5, 0.074)
		var far_a := Vector3(a.x * face.x * 0.5, a.y * face.y * 0.5, -0.018)
		var far_b := Vector3(b.x * face.x * 0.5, b.y * face.y * 0.5, -0.018)
		for vertex in [near_a, near_b, far_b, near_a, far_b, far_a]:
			well.add_vertex(vertex)
	well.generate_normals()
	var bezel := mesh(well.commit(), Vector3.ZERO, rubber)
	bezel.reparent(crt_mount, false)
	for side in [-1, 1]:
		var horizontal := box(Vector3(0.776, 0.017, 0.027), Vector3(0, side * 0.315, 0.073), steel)
		horizontal.reparent(crt_mount, false)
		var vertical := box(Vector3(0.017, 0.615, 0.027), Vector3(side * 0.379, 0, 0.073), steel)
		vertical.reparent(crt_mount, false)

	var screen := QuadMesh.new()
	screen.size = CRT_VISIBLE_SIZE
	screen_material = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : filter_linear, repeat_disable, source_color;
uniform bool has_picture = false;
void fragment() {
	vec2 corner = max(abs(UV - vec2(0.5)) - vec2(0.477, 0.469), vec2(0.0));
	if (length(corner) > 0.025) { discard; }
	ALBEDO = has_picture ? texture(picture, UV).bgr : vec3(0.020, 0.031, 0.048);
}
"""
	screen_material.shader = shader
	var glass := mesh(screen, Vector3(0, 0, -0.017), screen_material)
	glass.name = "CRT glass"
	glass.reparent(crt_mount, false)
	status = label("Waiting for MAME", Vector3(0, 0, -0.012), 32, 0.0015)
	status.reparent(crt_mount, false)
	crt_mount.rotation_degrees.x = CRT_TILT_DEGREES

	box(Vector3(0.782, 0.124, 0.187), Vector3(0, 0.970, 0.064), charcoal)
	print_decal("ControlStrip", Vector2(0.771, 0.106), Vector3(0, 0.967, 0.159))
	control("◀", 6, Vector3(-0.322, 0.970, 0.172), blue)
	control("START", 5, Vector3(-0.211, 0.970, 0.172), lamp("start1", Color("#63f8c1")))
	add_lamp_effect("start1", Vector3(-0.211, 0.970, 0.192), Vector2(0.095, 0.065))
	control("▶", 7, Vector3(-0.100, 0.970, 0.172), blue)
	control("P2", -1, Vector3(0.211, 0.970, 0.172), lamp("start2", Color("#ffa8be")))
	add_lamp_effect("start2", Vector3(0.211, 0.970, 0.192), Vector2(0.095, 0.065))
	label("RHYTHM SYSTEM", Vector3(0, 0.866, 0.052), 25, 0.0009)

func build_marquee() -> void:
	const CENTER := 1.997
	var tower_grille := finish(preload("res://SpeakerGrille.gdshader"))
	tower_grille.set_shader_parameter("round_face", false)
	tower_grille.set_shader_parameter("perforations", Vector2(32, 15))
	tower_grille.set_shader_parameter("finish_value", 0.32)
	box(Vector3(0.312, 0.125, 0.218), Vector3(0, 1.706, -0.070), gasket)
	box(Vector3(MARQUEE_WIDTH + 0.025, HEIGHT - 1.739, 0.207),
		Vector3(0, (HEIGHT + 1.739) * 0.5, -0.082), charcoal)
	for side in [-1, 1]:
		var name := "left" if side < 0 else "right"
		var tint := Color("#4cbeff") if side < 0 else Color("#ff527f")
		var tower_x: float = side * 0.447
		lamp_box("marquee_" + name, tint, Vector3(MARQUEE_WIDTH * 0.5, 0.482, 0.016),
			Vector3(side * (MARQUEE_WIDTH * 0.25), CENTER, 0.035))
		box(Vector3(0.167, 0.365, 0.098), Vector3(tower_x, CENTER, -0.038), charcoal)
		tower_lens(name + "_high", Vector3(tower_x, CENTER + 0.133, 0.042), Color("#ffd185"))
		tower_lens(name + "_low", Vector3(tower_x, CENTER - 0.133, 0.042), Color("#ff4776"))
		var speaker_case := box(Vector3(0.176, 0.095, 0.096),
			Vector3(tower_x, CENTER, 0.021), gasket)
		speaker_case.name = "Marquee speaker " + name
		var speaker_face := QuadMesh.new()
		speaker_face.size = Vector2(0.155, 0.072)
		mesh(speaker_face, Vector3(tower_x, CENTER, 0.071), tower_grille)
	lamp_box("neon_top", Color("#d4ecff"), Vector3(0.524, 0.022, 0.020), Vector3(0, 1.731, 0.045))
	marquee_material = print_decal("Marquee", Vector2(MARQUEE_WIDTH, 0.484), Vector3(0, CENTER, 0.046))

func tower_lens(id: String, at: Vector3, tint: Color) -> void:
	box(Vector3(0.119, 0.103, 0.05), at - Vector3.BACK * 0.014, gasket)
	var lens := SphereMesh.new()
	lens.radius = 0.043
	lens.height = 0.086
	var diffuser := mesh(lens, at, lamp(id, tint))
	diffuser.scale.z = 0.31
	add_lamp_effect(id, at + Vector3.BACK * 0.017, Vector2(0.086, 0.086))

func build_stage(player: int) -> void:
	var x := P1_X if player == 1 else -P1_X
	box(Vector3(PAD_WIDTH, STAGE_TOP - 0.018, STAGE_DEPTH),
		Vector3(x, (STAGE_TOP - 0.018) / 2 + 0.006, STAGE_Z), charcoal)
	box(Vector3(PAD_WIDTH - 0.035, 0.018, STAGE_DEPTH - 0.048),
		Vector3(x, 0.010, STAGE_Z), gasket)
	for side in [-1, 1]:
		box(Vector3(0.014, 0.096, STAGE_DEPTH - 0.034),
			Vector3(x + side * (PAD_WIDTH * 0.5 - 0.012), 0.076, STAGE_Z), steel)
	box(Vector3(PAD_WIDTH - 0.006, 0.016, STAGE_DEPTH - 0.006),
		Vector3(x, STAGE_TOP - 0.021, STAGE_Z), gasket)
	for edge in [-1, 1]:
		box(Vector3(PAD_WIDTH - 0.008, 0.105, 0.011),
			Vector3(x, 0.082, STAGE_Z + (STAGE_DEPTH / 2.0) * edge), steel)
		box(Vector3(PAD_WIDTH - 0.008, 0.009, 0.112),
			Vector3(x, STAGE_TOP - 0.006, STAGE_Z + 0.474 * edge), steel)
	print_decal("StageStrip", Vector2(0.76, 0.076), Vector3(x, 0.085, STAGE_Z + STAGE_DEPTH * 0.5 + 0.007))
	label("PLAYER %d" % player, Vector3(x, 0.085, STAGE_Z + STAGE_DEPTH * 0.5 + 0.008), 20, 0.00083)
	var grid := 0.277
	var screw_positions := PackedVector3Array()
	var panels := {
		Vector2i(0, -1): ["up", "↑", Color("#ff5979")],
		Vector2i(0, 1): ["down", "↓", Color("#ff5979")],
		Vector2i(-1, 0): ["left", "←", Color("#50b4fc")],
		Vector2i(1, 0): ["right", "→", Color("#50b4fc")]
	}
	for row in range(-1, 2):
		for column in range(-1, 2):
			var key := Vector2i(column, row)
			var at := Vector3(x + grid * column, STAGE_TOP - 0.009, STAGE_Z + grid * row)
			var surface: Material = steel
			if panels.has(key):
				var panel: Array = panels[key]
				var id := "foot %dp %s" % [player, panel[0]]
				surface = lamp(id, panel[2])
				add_lamp_effect(id, at + Vector3.UP * 0.010, Vector2(0.267, 0.267), true)
				var arrow := label(panel[1], at + Vector3(0, 0.011, 0), 86, 0.0024)
				arrow.rotation.x = -PI / 2.0
			box(Vector3(grid - 0.010, 0.018, grid - 0.010), at, surface)
			for dz in [-1, 1]:
				for dx in [-1, 1]:
					var corner := at + Vector3(dx * 0.115, 0.010, dz * 0.115)
					if panels.has(key):
						box(Vector3(0.036, 0.003, 0.036), corner, steel)
					screw_positions.append(corner + Vector3.UP * 0.002)
	add_stage_screws(screw_positions)
	build_handrail(x, player)

func build_handrail(x: float, player: int) -> void:
	var rear := STAGE_Z + STAGE_DEPTH * 0.5 - 0.083
	var half_width := 0.298
	var bend := 0.166
	var top := STAGE_TOP + 1.040
	var shoulder := top - bend
	var points := PackedVector2Array([
		Vector2(-half_width, STAGE_TOP + 0.022),
		Vector2(-half_width, STAGE_TOP + 0.75),
	])
	for step in range(9):
		var angle := PI - PI * 0.5 * step / 8.0
		points.append(Vector2(-half_width + bend + bend * cos(angle), shoulder + bend * sin(angle)))
	for step in range(9):
		var angle := PI * 0.5 - PI * 0.5 * step / 8.0
		points.append(Vector2(half_width - bend + bend * cos(angle), shoulder + bend * sin(angle)))
	points.append(Vector2(half_width, STAGE_TOP + 0.75))
	points.append(Vector2(half_width, STAGE_TOP + 0.022))

	var finish := material(Color.WHITE, 0.34)
	finish.vertex_color_use_as_albedo = true
	finish.roughness = 0.37
	var grip := Color("#344d8d") if player == 1 else Color("#c24c72")
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 14
	for i in range(points.size()):
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var cross_section := Vector2(-tangent.y, tangent.x)
		for j in range(SEGMENTS):
			var angle := TAU * j / SEGMENTS
			var normal := Vector3(cross_section.x * cos(angle), cross_section.y * cos(angle), sin(angle))
			surface.set_normal(normal)
			surface.set_color(Color("#151725").lerp(grip,
				smoothstep(STAGE_TOP + 0.75, STAGE_TOP + 0.86, points[i].y)))
			surface.add_vertex(Vector3(points[i].x, points[i].y, 0) + normal * 0.0285)
	for i in range(points.size() - 1):
		for j in range(SEGMENTS):
			var a := i * SEGMENTS + j
			var b := i * SEGMENTS + (j + 1) % SEGMENTS
			for index in [a, a + SEGMENTS, b, b, a + SEGMENTS, b + SEGMENTS]:
				surface.add_index(index)
	var rail := mesh(surface.commit(), Vector3(x, 0, rear), finish)
	rail.name = "Rounded handrail %d" % player
	for side in [-1, 1]:
		var mount_x: float = x + side * half_width
		box(Vector3(0.109, 0.019, 0.128), Vector3(mount_x, STAGE_TOP - 0.001, rear), steel)
		tube(Vector3(mount_x, STAGE_TOP + 0.004, rear),
			Vector3(mount_x, STAGE_TOP + 0.061, rear), 0.041, gasket)

func add_stage_screws(positions: PackedVector3Array) -> void:
	var head := CylinderMesh.new()
	head.top_radius = 0.005
	head.bottom_radius = 0.0055
	head.height = 0.0024
	head.radial_segments = 10
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = head
	batch.instance_count = positions.size()
	for index in range(positions.size()):
		batch.set_instance_transform(index, Transform3D(Basis.IDENTITY, positions[index]))
	var heads := MultiMeshInstance3D.new()
	heads.multimesh = batch
	heads.material_override = fastener
	add_child(heads)

static func lamp_on(groups: Array, values: Dictionary) -> bool:
	for group in groups:
		var present := false
		for name in group:
			present = present or values.has(name)
			if values.get(name, 0) != 0:
				return true
		if present:
			return false
	return false

func update_lamps(values: Dictionary) -> void:
	for id in show_lamps:
		var surface: StandardMaterial3D = show_lamps[id]
		var lit := lamp_on(LAMPS.get(id, [[id]]), values)
		if surface.emission_enabled == lit:
			continue
		surface.emission_enabled = lit
		for effect: Node3D in lamp_effects[id]:
			effect.visible = lit
	if marquee_material != null:
		marquee_material.set_shader_parameter("backlight", Vector2(
			float(show_lamps["marquee_left"].emission_enabled),
			float(show_lamps["marquee_right"].emission_enabled)))

func show_frame(frame: Dictionary) -> void:
	var picture := Image.create_from_data(frame.width, frame.height, false, Image.FORMAT_RGBA8, frame.pixels)
	if screen_texture == null or Vector2i(screen_texture.get_size()) != picture.get_size():
		screen_texture = ImageTexture.create_from_image(picture)
		screen_material.set_shader_parameter("picture", screen_texture)
	else:
		screen_texture.update(picture)
	screen_material.set_shader_parameter("has_picture", true)
	status.hide()
	update_lamps(frame.lamps)

func waiting() -> void:
	screen_material.set_shader_parameter("has_picture", false)
	status.show()
	update_lamps({})
