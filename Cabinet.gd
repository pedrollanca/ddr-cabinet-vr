class_name DanceCabinet
extends Node3D

# Konami two-player service dimensions, metres. Small trim pieces are modeled by eye.
const WIDTH := 1.210
const HEIGHT := 2.252
const DEPTH := 0.730
const PAD_WIDTH := 0.890
const STAGE_DEPTH := 1.080
const STAGE_TOP := 0.150
const STAGE_Z := 1.035
const P1_X := -PAD_WIDTH / 2.0
const CRT_TILT_DEGREES := -8.0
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
	box(Vector3(WIDTH, 1.88, DEPTH), Vector3(0, 0.94, -DEPTH / 2.0), charcoal)
	box(Vector3(1.12, 1.02, 0.048), Vector3(0, 1.32, 0.02), blue)
	for side in [-1, 1]:
		box(Vector3(0.027, 1.47, 0.065), Vector3(side * 0.582, 1.15, 0.008), steel)
	box(Vector3(1.18, 0.066, 0.048), Vector3(0, 0.10, 0.009), rubber)
	box(Vector3(1.097, 0.65, 0.040), Vector3(0, 0.463, 0.010), gasket)
	box(Vector3(1.08, 0.013, 0.045), Vector3(0, 0.789, 0.031), steel)
	crt_mount = Node3D.new()
	crt_mount.position = Vector3(0, 1.405, 0.108)
	add_child(crt_mount)
	var trim := box(Vector3(0.812, 0.635, 0.057), Vector3(0, 0, -0.033), steel)
	trim.reparent(crt_mount, false)
	var bezel := box(Vector3(0.785, 0.613, 0.059), Vector3(0, 0, -0.031), rubber)
	bezel.reparent(crt_mount, false)
	var screen := QuadMesh.new()
	screen.size = Vector2(0.72, 0.54)
	screen_material = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : filter_linear, repeat_disable, source_color;
uniform bool has_picture = false;
void fragment() {
	ALBEDO = has_picture ? texture(picture, UV).bgr : vec3(0.025, 0.039, 0.062);
}
"""
	screen_material.shader = shader
	var glass := mesh(screen, Vector3(0, 0, 0.003), screen_material)
	glass.reparent(crt_mount, false)
	status = label("Waiting for MAME", Vector3(0, 0, 0.007), 32, 0.0015)
	status.reparent(crt_mount, false)
	crt_mount.rotation_degrees.x = CRT_TILT_DEGREES

	box(Vector3(WIDTH, HEIGHT - 1.88, 0.45), Vector3(0, (HEIGHT + 1.88) / 2, -0.155), blue)
	for side in [-1, 1]:
		var name := "left" if side < 0 else "right"
		var tint := Color("#4cbeff") if side < 0 else Color("#ff527f")
		print_decal("SideStripe", Vector2(0.57, 1.46),
			Vector3(side * (WIDTH * 0.5 + 0.0015), 0.99, -0.365), side * PI * 0.5)
		lamp_box("marquee_" + name, tint, Vector3(0.55, 0.23, 0.029), Vector3(side * 0.279, 2.061, 0.075))
		for level in ["high", "low"]:
			var y := 1.66 if level == "high" else 1.23
			lamp_box(name + "_" + level, tint, Vector3(0.052, 0.25, 0.032), Vector3(side * 0.536, y, 0.061))
		var woofer := TorusMesh.new()
		woofer.inner_radius = 0.132
		woofer.outer_radius = 0.152
		var woofer_mat: StandardMaterial3D
		if show_lamps.has("neon_woofer"):
			woofer_mat = show_lamps["neon_woofer"]
		else:
			woofer_mat = lamp("neon_woofer", Color("#ff566e"))
		var ring := mesh(woofer, Vector3(side * 0.365, 0.413, 0.060), woofer_mat)
		ring.rotation.x = PI / 2.0
		add_lamp_effect("neon_woofer", ring.position + Vector3.BACK * 0.015, Vector2(0.31, 0.31), false, true)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.121
		cone.bottom_radius = 0.121
		cone.height = 0.043
		mesh(cone, Vector3(side * 0.365, 0.413, 0.023), rubber).rotation.x = PI / 2.0
		var grille_face := QuadMesh.new()
		grille_face.size = Vector2(0.241, 0.241)
		mesh(grille_face, Vector3(side * 0.365, 0.413, 0.055), grille)

	lamp_box("neon_top", Color("#d4ecff"), Vector3(0.965, 0.042, 0.035), Vector3(0, 2.205, 0.079))
	marquee_material = print_decal("Marquee", Vector2(1.108, 0.232), Vector3(0, 2.061, 0.091))
	label("RHYTHM SYSTEM", Vector3(0, 1.910, 0.084), 21, 0.00080)
	box(Vector3(1.095, 0.14, 0.10), Vector3(0, 0.997, 0.051), steel)
	print_decal("ControlStrip", Vector2(1.071, 0.129), Vector3(0, 0.997, 0.102))
	control("◀", 6, Vector3(-0.43, 1.0, 0.117), blue)
	control("START", 5, Vector3(-0.306, 1.0, 0.117), lamp("start1", Color("#63f8c1")))
	add_lamp_effect("start1", Vector3(-0.306, 1.0, 0.137), Vector2(0.095, 0.065))
	control("▶", 7, Vector3(-0.182, 1.0, 0.117), blue)
	control("P2", -1, Vector3(0.306, 1.0, 0.117), lamp("start2", Color("#ffa8be")))
	add_lamp_effect("start2", Vector3(0.306, 1.0, 0.137), Vector2(0.095, 0.065))
	box(Vector3(0.224, 0.379, 0.033), Vector3(0, 0.555, 0.029), steel)
	box(Vector3(0.203, 0.357, 0.028), Vector3(0, 0.555, 0.049), gasket)
	box(Vector3(0.076, 0.010, 0.018), Vector3(0, 0.491, 0.068), steel)
	box(Vector3(0.053, 0.004, 0.015), Vector3(0, 0.491, 0.071), rubber)
	box(Vector3(0.065, 0.046, 0.019), Vector3(0, 0.442, 0.067), charcoal)
	print_decal("CoinNotice", Vector2(0.116, 0.062), Vector3(0, 0.696, 0.065))
	control("COIN", 4, Vector3(0, 0.605, 0.080), material(Color("#9d452a")))

	for player in [1, 2]:
		build_stage(player)

func build_stage(player: int) -> void:
	var x := P1_X if player == 1 else -P1_X
	box(Vector3(PAD_WIDTH, STAGE_TOP - 0.018, STAGE_DEPTH),
		Vector3(x, (STAGE_TOP - 0.018) / 2, STAGE_Z), steel)
	box(Vector3(PAD_WIDTH - 0.006, 0.016, STAGE_DEPTH - 0.006),
		Vector3(x, STAGE_TOP - 0.021, STAGE_Z), gasket)
	for edge in [-1, 1]:
		box(Vector3(PAD_WIDTH - 0.008, 0.047, 0.011),
			Vector3(x, 0.103, STAGE_Z + (STAGE_DEPTH / 2.0) * edge), steel)
		box(Vector3(PAD_WIDTH - 0.008, 0.009, 0.112),
			Vector3(x, STAGE_TOP - 0.006, STAGE_Z + 0.474 * edge), steel)
	print_decal("StageStrip", Vector2(0.84, 0.041), Vector3(x, 0.103, STAGE_Z + STAGE_DEPTH * 0.5 + 0.007))
	label("PLAYER %d" % player, Vector3(x, 0.104, STAGE_Z + STAGE_DEPTH * 0.5 + 0.008), 20, 0.00083)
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
	var bar := material(Color("#982a3c"), 0.56)
	var rear := STAGE_Z + STAGE_DEPTH / 2.0 - 0.050
	var left := Vector3(x - 0.28, 1.20, rear)
	var right := Vector3(x + 0.28, 1.20, rear)
	for mount in [left, right]:
		box(Vector3(0.106, 0.018, 0.089), Vector3(mount.x, STAGE_TOP, rear - 0.017), steel)
		tube(Vector3(mount.x, STAGE_TOP, rear), Vector3(mount.x, STAGE_TOP + 0.060, rear), 0.037, gasket)
	tube(Vector3(left.x, STAGE_TOP, rear), left, 0.028, bar)
	tube(Vector3(right.x, STAGE_TOP, rear), right, 0.028, bar)
	tube(left, right, 0.028, bar)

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
