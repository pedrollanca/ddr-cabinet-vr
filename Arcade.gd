extends Node3D

const Bridge = preload("res://Bridge.gd")
const Cabinet = preload("res://Cabinet.gd")
const Room = preload("res://Room.gd")
const DEFAULT_TOUCH := ["left", "down", "up", "right"]
const TOUCH_BUTTONS := ["X", "Y", "B", "A"]
const DESKTOP_GAME_KEYS := [KEY_A, KEY_S, KEY_W, KEY_D, KEY_5, KEY_ENTER, KEY_Q, KEY_E]
const WALK_SPEED := 2.0
const LOOK_SENSITIVITY := 0.0024

var touch_bits: Array[int] = [1, 2, 4, 8]
var bridge := Bridge.new()
var cabinet := Cabinet.new()
var preview := false
var last_frame := 0
var last_frame_time := 0
var origin: XROrigin3D
var desktop_camera: Camera3D
var desktop_looking := false
var left: XRController3D
var right: XRController3D
var use_xr := false
var xr_focused := true
var window_focused := true
var trigger_down := false
var click_down := false
var stick_down := false
var reset_view_down := false
var view_offset := Vector3.ZERO
var view_saved := Vector3.ZERO
var ray_action := -1
var preview_time := -1
var hover_beam: MeshInstance3D

func _ready() -> void:
	load_touch_controls()
	if "--msaa=2" in OS.get_cmdline_user_args():
		get_viewport().msaa_3d = Viewport.MSAA_2X
	preview = "--preview" in OS.get_cmdline_user_args()
	add_child(cabinet)
	cabinet.build()
	var room := Room.new()
	add_child(room)
	room.build(Room.selection(OS.get_cmdline_user_args()))
	var xr := XRServer.find_interface("OpenXR")
	use_xr = xr != null and xr.is_initialized()
	if use_xr:
		setup_xr(xr)
	else:
		desktop_camera = Camera3D.new()
		desktop_camera.position = Vector3(-0.34, 1.91, 2.65)
		desktop_camera.fov = 71.0
		add_child(desktop_camera)
		desktop_camera.look_at(Vector3(0, 0.995, 0.43))
		if "--xr-mode" in OS.get_cmdline_args() and "on" in OS.get_cmdline_args():
			push_warning("OpenXR did not initialize. Check the active Quest Link runtime.")
	get_window().focus_entered.connect(func(): window_focused = true)
	get_window().focus_exited.connect(func():
		window_focused = false
		stop_desktop_look())

func stop_desktop_look() -> void:
	if desktop_looking:
		desktop_looking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
	if use_xr or desktop_camera == null or not window_focused:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			desktop_looking = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			stop_desktop_look()
	elif event is InputEventMouseMotion and desktop_looking:
		desktop_camera.rotation.y -= event.screen_relative.x * LOOK_SENSITIVITY
		desktop_camera.rotation.x = clampf(
			desktop_camera.rotation.x - event.screen_relative.y * LOOK_SENSITIVITY,
			-deg_to_rad(87.0), deg_to_rad(87.0))
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		stop_desktop_look()

static func desktop_direction(keys: Vector2, yaw: float) -> Vector3:
	var direction := Vector3(keys.x, 0, keys.y)
	return direction.limit_length().rotated(Vector3.UP, yaw)

func walk_desktop(delta: float) -> void:
	var sideways := int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT))
	var forward := int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP))
	var travel := desktop_direction(Vector2(sideways, forward), desktop_camera.rotation.y)
	desktop_camera.position += travel * WALK_SPEED * delta

func load_touch_controls() -> void:
	var config := ConfigFile.new()
	var error := config.load("user://controls.cfg")
	if error == ERR_FILE_NOT_FOUND:
		for index in range(TOUCH_BUTTONS.size()):
			config.set_value("arrows", TOUCH_BUTTONS[index], DEFAULT_TOUCH[index])
		config.save("user://controls.cfg")
		return
	if error != OK:
		push_warning("Could not read controls.cfg. Using default Touch controls.")
		return
	var assigned: Array[int] = []
	for index in range(TOUCH_BUTTONS.size()):
		var direction := str(config.get_value("arrows", TOUCH_BUTTONS[index], DEFAULT_TOUCH[index])).to_lower()
		var arrow := DEFAULT_TOUCH.find(direction)
		if arrow < 0 or (1 << arrow) in assigned:
			push_warning("Assign each direction once in controls.cfg. Using default Touch controls.")
			return
		assigned.append(1 << arrow)
	touch_bits = assigned

func setup_xr(xr: XRInterface) -> void:
	get_viewport().use_xr = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.physics_ticks_per_second = 90
	origin = XROrigin3D.new()
	var view := ConfigFile.new()
	if view.load("user://view.cfg") == OK:
		var saved: Variant = view.get_value("position", "offset", Vector3.ZERO)
		if saved is Vector3 and saved.is_finite():
			view_offset = limit_view_offset(saved)
	view_saved = view_offset
	origin.position = stage_origin() + view_offset
	add_child(origin)
	origin.add_child(XRCamera3D.new())
	left = make_controller("left_hand", Color("#52c8f6"))
	right = make_controller("right_hand", Color("#fd6686"))
	var beam := BoxMesh.new()
	beam.size = Vector3(0.003, 0.003, 1.0)
	var surface := Cabinet.material(Color("#47caff"))
	surface.emission_enabled = true
	surface.emission = Color("#47caff")
	hover_beam = MeshInstance3D.new()
	hover_beam.mesh = beam
	hover_beam.material_override = surface
	right.add_child(hover_beam)
	hover_beam.hide()
	xr.connect("session_focussed", func(): xr_focused = true)
	xr.connect("session_visible", func(): xr_focused = false)
	xr.connect("session_stopping", func(): xr_focused = false)
	RenderingServer.frame_post_draw.connect(notify_xr_ready, CONNECT_ONE_SHOT)

func notify_xr_ready() -> void:
	if bridge.folder.is_empty():
		return
	var marker := FileAccess.open(bridge.folder.path_join("xr-ready.txt"), FileAccess.WRITE)
	if marker != null:
		marker.store_line("OpenXR viewport ready")

static func stage_origin() -> Vector3:
	return Vector3(Cabinet.P1_X, Cabinet.STAGE_TOP, Cabinet.STAGE_Z)

static func limit_view_offset(value: Vector3) -> Vector3:
	return value.clamp(Vector3(-0.55, -0.55, -0.52), Vector3(0.55, 0.60, 1.40))

static func stick_axis(value: float) -> float:
	const DEAD_ZONE := 0.22
	return signf(value) * maxf(0.0, (absf(value) - DEAD_ZONE) / (1.0 - DEAD_ZONE))

func move_view(delta: float) -> void:
	var travel := Vector2.ZERO
	if left.get_is_active():
		travel = left.get_vector2(&"primary")
		var reset := left.is_button_pressed(&"primary_click")
		if reset and not reset_view_down:
			view_offset = Vector3.ZERO
		reset_view_down = reset
		if reset:
			travel = Vector2.ZERO
	else:
		reset_view_down = false
	var lift := right.get_vector2(&"primary").y if right.get_is_active() else 0.0
	var movement := Vector3(stick_axis(travel.x) * 0.45, stick_axis(lift) * 0.36,
		-stick_axis(travel.y) * 0.55)
	view_offset = limit_view_offset(view_offset + movement * delta)
	origin.position = stage_origin() + view_offset

func make_controller(hand: String, tint: Color) -> XRController3D:
	var controller := XRController3D.new()
	controller.tracker = StringName(hand)
	controller.pose = &"aim"
	origin.add_child(controller)
	var shape := SphereMesh.new()
	shape.radius = 0.027
	shape.height = 0.078
	var grip := MeshInstance3D.new()
	grip.mesh = shape
	grip.material_override = Cabinet.material(tint, 0.25)
	controller.add_child(grip)
	return controller

func aimed_action(from: Vector3, direction: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 3.5, 2)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return get_world_3d().direct_space_state.intersect_ray(query)

func _physics_process(delta: float) -> void:
	var bits := 0
	if use_xr:
		if xr_focused:
			move_view(delta)
		bits = xr_input()
	elif window_focused:
		for index in range(DESKTOP_GAME_KEYS.size()):
			if Input.is_physical_key_pressed(DESKTOP_GAME_KEYS[index]):
				bits |= 1 << index
		var pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if pressed and not click_down:
			var mouse := get_viewport().get_mouse_position()
			if desktop_looking:
				mouse = get_viewport().get_visible_rect().get_center()
			var hit := aimed_action(desktop_camera.project_ray_origin(mouse), desktop_camera.project_ray_normal(mouse))
			ray_action = -1 if hit.is_empty() else int(hit.collider.get_meta("action"))
		if not pressed:
			ray_action = -1
		click_down = pressed
		if ray_action >= 0:
			bits |= 1 << ray_action
	else:
		click_down = false
		ray_action = -1
	bridge.set_mask(bits)
	bridge.write_input()

func xr_input() -> int:
	var bits := 0
	if not xr_focused:
		ray_action = -1
		trigger_down = false
		hover_beam.hide()
		return 0
	if left.get_is_active():
		bits |= touch_bits[0] if left.is_button_pressed(&"ax_button") else 0
		bits |= touch_bits[1] if left.is_button_pressed(&"by_button") else 0
	if not right.get_is_active():
		ray_action = -1
		trigger_down = false
		hover_beam.hide()
		return bits
	bits |= touch_bits[2] if right.is_button_pressed(&"by_button") else 0
	bits |= touch_bits[3] if right.is_button_pressed(&"ax_button") else 0
	var hit := aimed_action(right.global_position, -right.global_basis.z.normalized())
	var hit_exists := not hit.is_empty()
	hover_beam.visible = hit_exists
	if hit_exists:
		var end: Vector3 = hit.position
		var length := end.distance_to(right.global_position)
		hover_beam.position.z = -length / 2.0
		hover_beam.scale.z = length
	var pressed := right.get_float(&"trigger") > 0.55 or right.is_button_pressed(&"trigger_click")
	if pressed and not trigger_down:
		ray_action = int(hit.collider.get_meta("action")) if hit_exists else -1
	if not pressed:
		ray_action = -1
	trigger_down = pressed
	if ray_action >= 0:
		bits |= 1 << ray_action
	var stick := right.is_button_pressed(&"primary_click")
	if stick and not stick_down:
		XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)
	stick_down = stick
	return bits

func _process(delta: float) -> void:
	if not use_xr and window_focused:
		walk_desktop(delta)
	var now := Time.get_ticks_msec()
	if preview:
		draw_preview(now)
		return
	var frame := bridge.read_frame(last_frame)
	if not frame.is_empty():
		last_frame = frame.id
		last_frame_time = now
		cabinet.show_frame(frame)
	elif last_frame != 0 and not cabinet.status.visible and now - last_frame_time > 600:
		cabinet.waiting()

func draw_preview(now: int) -> void:
	var step := int(now / 260.0)
	if step == preview_time:
		return
	preview_time = step
	cabinet.status.text = "CABINET PREVIEW"
	var directions := ["left", "down", "up", "right"]
	var lamps := {
		"halogen 1": step % 2, "halogen 2": (step + 1) % 2,
		"neon woofer": step % 2, "neon top": 1, "lamp0": 1,
		"body left high": (step + 1) % 2, "body right low": step % 2,
		"foot 1p " + directions[step % 4]: 1, "foot 2p " + directions[(step + 2) % 4]: 1
	}
	cabinet.update_lamps(lamps)

func _exit_tree() -> void:
	stop_desktop_look()
	bridge.set_mask(0)
	if use_xr and view_saved != view_offset:
		var view := ConfigFile.new()
		view.set_value("position", "offset", view_offset)
		if view.save("user://view.cfg") != OK:
			push_warning("Could not save the VR viewing position.")
