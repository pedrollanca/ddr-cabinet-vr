class_name ArcadeRoom
extends Node3D

const Cabinet = preload("res://Cabinet.gd")
const OPTIONS := ["empty", "bedroom", "arcade", "space"]
const ARCADE_TITLES := ["CHROMA MAZE", "IRON DUEL", "ORBIT RUN", "COAST RALLY", "COURT KINGS", "NEON SIEGE"]
const ACCENTS := [
	Color("#efad3f"), Color("#e96578"), Color("#53d7d1"),
	Color("#719ef6"), Color("#7ecc72"), Color("#bf80e3")
]

var environment: Environment
var selected := "empty"
var paint := Cabinet.material(Color("#232532"))
var dark := Cabinet.material(Color("#10131b"))
var metal := Cabinet.material(Color("#5a6172"), 0.38)
var wood := Cabinet.material(Color("#72503d"))
var props := Node3D.new()

static func selection(args: PackedStringArray) -> String:
	for arg in args:
		if arg.begins_with("--room="):
			var requested := arg.trim_prefix("--room=")
			if requested in OPTIONS:
				return requested
	return "empty"

func build(room_name: String) -> void:
	selected = room_name if room_name in OPTIONS else "empty"
	add_child(props)
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#030407")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#bac9e5")
	environment.ambient_light_energy = 0.30
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	light_at(Vector3(0, 1.75, 0.92), Color("#c7d5ed"), 0.48, 2.6)
	match selected:
		"bedroom": build_bedroom()
		"arcade": build_arcade()
		"space": build_space()
		_: solid(props, Vector3(8, 0.1, 7), Vector3(0, -0.05, 1.5),
			Cabinet.material(Color("#10121a"), 0.1))

func solid(parent: Node3D, size: Vector3, at: Vector3, finish: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = finish
	instance.position = at
	parent.add_child(instance)
	return instance

func lit_panel(parent: Node3D, size: Vector3, at: Vector3, tint: Color, strength := 0.8) -> void:
	var finish := Cabinet.material(tint.darkened(0.40))
	finish.emission_enabled = true
	finish.emission = tint
	finish.emission_energy_multiplier = strength
	solid(parent, size, at, finish)

func sign_text(parent: Node3D, line: String, at: Vector3, size: float) -> void:
	var sign := Label3D.new()
	sign.text = line
	sign.pixel_size = size
	sign.font_size = 48
	sign.outline_size = 3
	sign.position = at
	parent.add_child(sign)

func artwork(parent: Node3D, size: Vector2, at: Vector3, drawing: String, brightness: float) -> MeshInstance3D:
	var image := Image.new()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="480" height="320" viewBox="0 0 480 320">%s</svg>' % drawing
	image.load_svg_from_string(svg)
	image.generate_mipmaps()
	var finish := Cabinet.material(Color.WHITE)
	finish.albedo_texture = ImageTexture.create_from_image(image)
	finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	finish.emission_enabled = true
	finish.emission_texture = finish.albedo_texture
	finish.emission_energy_multiplier = brightness
	var shape := QuadMesh.new()
	shape.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.position = at
	instance.material_override = finish
	parent.add_child(instance)
	return instance

func light_at(at: Vector3, tint: Color, power: float, radius: float) -> void:
	var fixture := OmniLight3D.new()
	fixture.position = at
	fixture.light_color = tint
	fixture.light_energy = power
	fixture.omni_range = radius
	add_child(fixture)

func walls(width: float, front: float, rear: float, height: float, floor_tint: Color, wall_tint: Color) -> void:
	var wall := Cabinet.material(wall_tint)
	var span := rear - front
	var middle := (front + rear) * 0.5
	solid(props, Vector3(width, 0.10, span), Vector3(0, -0.05, middle), Cabinet.material(floor_tint))
	for end in [front, rear]:
		solid(props, Vector3(width, height, 0.12), Vector3(0, height * 0.5, end), wall)
	for side in [-1, 1]:
		solid(props, Vector3(0.12, height, span), Vector3(side * width * 0.5, height * 0.5, middle), wall)
	solid(props, Vector3(width, 0.1, span), Vector3(0, height + 0.05, middle), wall)

func build_bedroom() -> void:
	walls(7.6, -2.45, 4.8, 2.85, Color("#3d3028"), Color("#313648"))
	environment.ambient_light_energy = 0.39
	light_at(Vector3(-2.4, 1.64, -0.72), Color("#877dff"), 1.0, 3.6)
	light_at(Vector3(2.35, 1.85, -0.5), Color("#ffd4ac"), 0.85, 3.5)
	light_at(Vector3(0.4, 2.48, 2.25), Color("#edc8ac"), 0.66, 4.0)

	var desk := Node3D.new()
	desk.name = "Desktop computer"
	desk.position = Vector3(-2.30, 0, -1.42)
	props.add_child(desk)
	solid(desk, Vector3(1.74, 0.08, 0.68), Vector3(0, 0.76, 0), wood)
	for side in [-1, 1]:
		solid(desk, Vector3(0.10, 0.72, 0.56), Vector3(side * 0.73, 0.36, 0), dark)
	solid(desk, Vector3(0.69, 0.40, 0.07), Vector3(-0.14, 1.14, -0.12), dark)
	solid(desk, Vector3(0.08, 0.17, 0.08), Vector3(-0.14, 0.87, -0.12), metal)
	artwork(desk, Vector2(0.65, 0.36), Vector3(-0.14, 1.14, -0.083), screen_art(2), 0.7)
	var keyboard := solid(desk, Vector3(0.42, 0.023, 0.16), Vector3(-0.14, 0.815, 0.20), dark)
	for row in range(4):
		lit_panel(keyboard, Vector3(0.38, 0.002, 0.009), Vector3(0, 0.012, 0.018 * row - 0.032),
			Color("#9176e8"), 0.40)
	solid(desk, Vector3(0.062, 0.028, 0.10), Vector3(0.22, 0.82, 0.20), metal)
	solid(desk, Vector3(0.27, 0.51, 0.42), Vector3(0.60, 1.055, -0.07), dark)
	for stripe in range(3):
		lit_panel(desk, Vector3(0.14, 0.025, 0.005), Vector3(0.60, 1.22 - stripe * 0.062, 0.143),
			Color("#7c76ff"))
	solid(desk, Vector3(0.49, 0.10, 0.50), Vector3(-0.29, 0.46, 0.98), paint)
	solid(desk, Vector3(0.49, 0.53, 0.075), Vector3(-0.29, 0.76, 1.19), paint)
	solid(desk, Vector3(0.13, 0.38, 0.13), Vector3(-0.29, 0.22, 0.98), metal)

	var bed := Node3D.new()
	bed.name = "Bed and nightstand"
	bed.position = Vector3(2.42, 0, 0.65)
	props.add_child(bed)
	solid(bed, Vector3(1.43, 0.32, 2.29), Vector3(0, 0.22, 0), wood)
	solid(bed, Vector3(1.37, 0.18, 2.16), Vector3(0, 0.47, 0), Cabinet.material(Color("#c1b9b1")))
	solid(bed, Vector3(1.42, 0.94, 0.09), Vector3(0, 0.47, -1.13), wood)
	var cover := Cabinet.material(Color("#354c78"))
	solid(bed, Vector3(1.39, 0.10, 1.56), Vector3(0, 0.59, 0.27), cover)
	for stripe in range(5):
		solid(bed, Vector3(1.36, 0.006, 0.021), Vector3(0, 0.643, 0.13 + stripe * 0.17),
			Cabinet.material(Color("#5d7091")))
	for side in [-1, 1]:
		var pillow := solid(bed, Vector3(0.57, 0.13, 0.32), Vector3(side * 0.33, 0.62, -0.70),
			Cabinet.material(Color("#d0c7bc")))
		pillow.rotation.y = side * 0.08
	solid(bed, Vector3(0.44, 0.53, 0.46), Vector3(0.98, 0.265, -0.78), wood)
	solid(bed, Vector3(0.034, 0.27, 0.034), Vector3(0.98, 0.66, -0.78), metal)
	lit_panel(bed, Vector3(0.20, 0.16, 0.20), Vector3(0.98, 0.83, -0.78), Color("#e9aa72"), 0.48)
	solid(props, Vector3(2.12, 0.009, 1.85), Vector3(-2.05, 0.006, 0.96),
		Cabinet.material(Color("#363653")))

	for index in range(3):
		var x: float = [-2.90, -1.85, 2.31][index]
		solid(props, Vector3(0.78, 0.58, 0.035), Vector3(x, 1.97, -2.37), dark)
		artwork(props, Vector2(0.72, 0.52), Vector3(x, 1.97, -2.350), screen_art(index), 0.22)
	for side in [-1, 1]:
		lit_panel(props, Vector3(1.72, 0.018, 0.025), Vector3(side * 1.95, 2.68, -2.38),
			Color("#9c88fc") if side < 0 else Color("#e29977"), 0.6)

func build_arcade() -> void:
	walls(11.0, -3.05, 6.5, 3.55, Color("#252131"), Color("#1e2134"))
	environment.ambient_light_energy = 0.36
	light_at(Vector3(-3.0, 2.55, 1.15), Color("#d483f1"), 0.9, 5)
	light_at(Vector3(3.1, 2.5, 1.3), Color("#66a4ec"), 0.9, 5)
	light_at(Vector3(0, 2.85, 4.6), Color("#a88eed"), 0.52, 5)
	for side in [-1, 1]:
		for index in range(3):
			var x: float = side * (1.65 + index * 1.10)
			var z := -1.08 + index * 0.36
			var machine := Node3D.new()
			machine.name = "Display cabinet %d %d" % [side, index]
			machine.position = Vector3(x, 0, z)
			machine.rotation.y = -side * (0.14 + 0.12 * index)
			props.add_child(machine)
			static_cabinet(machine, index + 3 * int(side > 0))
		var pinball := Node3D.new()
		pinball.name = "Display pinball %d" % side
		pinball.position = Vector3(side * 3.82, 0, 3.55)
		pinball.rotation.y = -side * 0.38
		props.add_child(pinball)
		static_pinball(pinball, 0 if side < 0 else 2)
		lit_panel(props, Vector3(0.028, 0.016, 8.5), Vector3(side * 1.18, 0.012, 1.56),
			Color("#ad63ed"), 0.35)
		lit_panel(props, Vector3(0.027, 0.04, 8.8), Vector3(side * 5.39, 2.96, 1.56),
			Color("#5e8fec"), 0.62)

func static_cabinet(machine: Node3D, style: int) -> void:
	var tint: Color = ACCENTS[style]
	var cabinet_paint := Cabinet.material(tint.darkened(0.54), 0.15)
	solid(machine, Vector3(0.79, 1.05, 0.69), Vector3(0, 0.525, 0), cabinet_paint)
	solid(machine, Vector3(0.72, 1.01, 0.57), Vector3(0, 1.41, -0.05), cabinet_paint)
	solid(machine, Vector3(0.695, 0.63, 0.06), Vector3(0, 1.35, 0.245), dark)
	solid(machine, Vector3(0.76, 0.13, 0.31), Vector3(0, 1.02, 0.29), dark)
	lit_panel(machine, Vector3(0.70, 0.20, 0.055), Vector3(0, 1.79, 0.245), tint, 0.45)
	sign_text(machine, ARCADE_TITLES[style], Vector3(0, 1.79, 0.276), 0.00118)
	artwork(machine, Vector2(0.61, 0.46), Vector3(0, 1.36, 0.278), screen_art(style), 0.9)
	artwork(machine, Vector2(0.67, 0.40), Vector3(0, 0.66, 0.348), screen_art(style), 0.14)
	solid(machine, Vector3(0.20, 0.20, 0.019), Vector3(0, 0.27, 0.35), dark)
	for button in range(4):
		var finish := Cabinet.material(tint if button % 2 == 0 else Color("#d9d5dc"))
		solid(machine, Vector3(0.043, 0.023, 0.044), Vector3(0.02 + button * 0.079, 1.10, 0.35), finish)
	solid(machine, Vector3(0.027, 0.10, 0.027), Vector3(-0.21, 1.13, 0.35), metal)
	solid(machine, Vector3(0.070, 0.063, 0.070), Vector3(-0.21, 1.19, 0.35), cabinet_paint)

func static_pinball(machine: Node3D, style: int) -> void:
	var paint_finish := Cabinet.material(ACCENTS[style].darkened(0.42))
	for x in [-0.25, 0.25]:
		for z in [-0.64, 0.64]:
			solid(machine, Vector3(0.057, 0.87, 0.055), Vector3(x, 0.435, z), metal)
	var tray := solid(machine, Vector3(0.68, 0.23, 1.65), Vector3(0, 0.91, 0), paint_finish)
	tray.rotation.x = 0.13
	var playfield := artwork(machine, Vector2(0.59, 1.54), Vector3(0, 1.029, 0.012), screen_art(style), 0.45)
	playfield.rotation.x = -PI * 0.5 + 0.13
	for side in [-1, 1]:
		var flipper := solid(playfield, Vector3(0.12, 0.027, 0.018),
			Vector3(side * 0.084, -0.59, 0.014), Cabinet.material(Color("#ecad72")))
		flipper.rotation.z = -side * 0.38
		solid(playfield, Vector3(0.021, 1.34, 0.041), Vector3(side * 0.277, 0.01, 0.027), metal)
	for index in range(3):
		var cap := CylinderMesh.new()
		cap.top_radius = 0.040
		cap.bottom_radius = 0.049
		cap.height = 0.031
		var bumper := MeshInstance3D.new()
		bumper.mesh = cap
		bumper.material_override = paint_finish
		bumper.position = Vector3((index - 1) * 0.15, 0.25 + 0.10 * (index % 2), 0.022)
		bumper.rotation.x = PI * 0.5
		playfield.add_child(bumper)
	solid(machine, Vector3(0.77, 0.59, 0.20), Vector3(0, 1.38, -0.75), dark)
	artwork(machine, Vector2(0.69, 0.48), Vector3(0, 1.44, -0.648), screen_art(style), 0.64)
	sign_text(machine, "COMET RUN" if style == 0 else "NIGHT ORBIT", Vector3(0, 1.24, -0.645), 0.00115)

func build_space() -> void:
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = Cabinet.finish(preload("res://SpaceSky.gdshader"))
	environment.sky = sky
	environment.ambient_light_energy = 0.34
	var landing := Cabinet.material(Color("#28364a"), 0.43)
	solid(props, Vector3(3.42, 0.16, 3.18), Vector3(0, -0.083, 0.43), landing)
	for side in [-1, 1]:
		lit_panel(props, Vector3(0.024, 0.009, 3.1), Vector3(side * 1.66, 0.006, 0.43),
			Color("#58b9e9"), 0.62)
	light_at(Vector3(1.45, 2.1, 1.2), Color("#7eadee"), 0.58, 3.8)

static func screen_art(style: int) -> String:
	match style:
		0:
			return '<rect width="480" height="320" fill="#10152d"/><path d="M38 32h404v256H38zM68 62h108v49H98v99h78v47H68zM412 62H304v49h78v99h-78v47h108zM207 60h66v38h-66zM205 130h70v62h-70zM208 222h64v39h-64z" fill="none" stroke="#6586f4" stroke-width="7"/><path d="M58 145H185M295 145h128M58 239H185M295 239h128M190 275h102" fill="none" stroke="#f9d27e" stroke-width="5" stroke-dasharray="2 12"/><path d="M157 130l18-6 14 12 1 23-18 9-17-12z" fill="#ffb53d"/><path d="M329 128l18 12v21l-18 10-18-10v-21z" fill="#e980a4"/><circle cx="321" cy="145" r="3" fill="#20203d"/><circle cx="336" cy="145" r="3" fill="#20203d"/>'
		1:
			return '<rect width="480" height="320" fill="#302247"/><path d="M0 205L92 106l44 39 91-58 82 74 90-83 81 105v137H0z" fill="#62415f"/><path d="M0 269h480v51H0z" fill="#4a2f45"/><path d="M25 27h169v13H25zm261 0h169v13H286z" fill="#eeb574"/><path d="M142 146h23l13 29 43-8 6 17-58 17-7 30 34 31H173l-28-21-24 21H91l34-37 7-48z" fill="#f18376"/><circle cx="152" cy="134" r="16" fill="#e9b78c"/><path d="M336 145h-23l-12 27-45-9-6 17 60 17 5 31-32 35h28l25-22 26 22h29l-35-37-7-48z" fill="#60b4da"/><circle cx="324" cy="132" r="16" fill="#dcae9a"/>'
		3:
			return '<rect width="480" height="320" fill="#4a637e"/><circle cx="369" cy="79" r="31" fill="#f4ac73"/><path d="M0 195l87-89 39 26 58-57 115 116 82-73 99 80v122H0z" fill="#253e53"/><path d="M172 320l52-152h31l78 152z" fill="#292d3b"/><path d="M250 320l-8-152" stroke="#fbda95" stroke-width="7" stroke-dasharray="16 12"/><path d="M158 272l25-31h86l30 31v28H158z" fill="#59c7d3"/><path d="M187 247h77l13 16H176z" fill="#172d40"/><path d="M170 286h24m70 0h24" stroke="#ff846b" stroke-width="8"/>'
		4:
			return '<rect width="480" height="320" fill="#284c50"/><rect x="46" y="34" width="388" height="252" rx="14" fill="#c58251" stroke="#ffd0a0" stroke-width="6"/><circle cx="240" cy="160" r="52" fill="none" stroke="#ffd0a0" stroke-width="5"/><path d="M240 34v252M48 106h90v110H48m384-110h-90v110h90" fill="none" stroke="#ffd0a0" stroke-width="5"/><path d="M134 147h39v45h-39zm170-11h39v45h-39z" fill="#3f79a1"/><path d="M194 96h37v45h-37zm68 93h39v44h-39z" fill="#a95262"/><circle cx="254" cy="148" r="11" fill="#623923"/>'
		5:
			return '<rect width="480" height="320" fill="#251834"/><path d="M0 240l72-94 56 19 73-99 63 82 79-19 64 62 73-37v166H0z" fill="#4c2761"/><path d="M23 274h434M66 249h351M119 226h243M11 319l171-105m287 105L296 214M148 319l65-105m119 105-62-105" fill="none" stroke="#b35acd" stroke-width="4"/><path d="M227 212l13-41 16 42 47 38-55-10-55 10z" fill="#78e3d0"/><path d="M74 108l29-19 33 16-9 16H88zm255-35l29-19 33 16-9 16h-39z" fill="#efa77d"/><path d="M239 149v-17m0-14V99" stroke="#f2d182" stroke-width="7"/>'
		_:
			return '<rect width="480" height="320" fill="#101d33"/><circle cx="352" cy="104" r="78" fill="#387c91"/><path d="M263 129l188-51M249 144l220-58" stroke="#b4dada" stroke-width="6"/><path d="M7 257l99-91 109 64 116-51 149 79v62H0z" fill="#164759"/><path d="M154 183l57-55 87 35-77 3-44 46z" fill="#f0bd91"/><path d="M103 220l49-37m-64 55 54-40" stroke="#7dfae7" stroke-width="5"/><path d="M32 62h3m78 15h4m100-33h5m234 166h4m-56 47h5m-313 22h4m190-21h5" stroke="#d3dce8" stroke-width="5"/>'
