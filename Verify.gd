extends SceneTree

const Bridge = preload("res://Bridge.gd")
const Cabinet = preload("res://Cabinet.gd")
const Arcade = preload("res://Arcade.gd")
const Room = preload("res://Room.gd")
var failures := 0

func expect(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: " + message)
		failures += 1

func fixture() -> PackedByteArray:
	var lamps := "foot 1p up\t1\nlamp0\t0".to_utf8_buffer()
	var bytes := PackedByteArray()
	bytes.resize(24 + lamps.size() + 8)
	bytes[0] = 68
	bytes[1] = 68
	bytes[2] = 82
	bytes[3] = 86
	bytes.encode_u32(4, 27)
	bytes.encode_u32(8, 2)
	bytes.encode_u32(12, 1)
	bytes.encode_u32(16, lamps.size())
	for index in range(lamps.size()):
		bytes[20 + index] = lamps[index]
	bytes[20 + lamps.size() + 2] = 99
	bytes.encode_u32(bytes.size() - 4, 27)
	return bytes

func _initialize() -> void:
	var bytes := fixture()
	var frame := Bridge.decode(bytes)
	expect(frame.get("id") == 27, "frame ID")
	expect(frame.get("lamps", {}).get("foot 1p up") == 1, "named lamp state")
	expect(frame.get("pixels", PackedByteArray()).size() == 8, "pixel payload length")
	bytes.encode_u32(bytes.size() - 4, 26)
	expect(Bridge.decode(bytes).is_empty(), "torn or mixed frame rejected")
	bytes = fixture()
	expect(Bridge.decode(bytes.slice(0, bytes.size() - 1)).is_empty(), "partial frame rejected")
	bytes.encode_u32(8, 4000)
	expect(Bridge.decode(bytes).is_empty(), "invalid dimensions rejected")
	expect(Cabinet.lamp_on([["missing"], ["fallback"]], {"fallback": 1}), "registered lamp fallback")
	expect(not Cabinet.lamp_on([["main"], ["fallback"]], {"main": 0, "fallback": 1}), "registered off suppresses fallback")
	var cabinet := Cabinet.new()
	root.add_child(cabinet)
	cabinet.build()
	expect(cabinet.crt_mount.rotation_degrees.x < 0.0, "CRT leans away from the player")
	expect(cabinet.status.get_parent() == cabinet.crt_mount, "screen status follows the CRT tilt")
	expect(cabinet.crt_mount.get_node("CRT glass").position.z < 0.0, "CRT glass is recessed")
	expect(cabinet.has_node("Marquee speaker left") and cabinet.has_node("Marquee speaker right"),
		"both marquee towers include a speaker")
	expect(cabinet.has_node("Rounded handrail 1") and cabinet.has_node("Rounded handrail 2"),
		"both players have rounded handrails")
	expect(cabinet.show_lamps["left_high"].emission.g > cabinet.show_lamps["left_low"].emission.g,
		"upper and lower lenses use different tints")
	expect(Arcade.stick_axis(0.12) == 0.0, "thumbstick drift stays in the dead zone")
	expect(is_equal_approx(Arcade.stick_axis(-1.0), -1.0), "thumbstick preserves movement direction")
	expect(Arcade.limit_view_offset(Vector3(0.0, 4.0, -3.0)).is_equal_approx(Vector3(0.0, 0.6, -0.52)),
		"view position cannot slide through the cabinet or above the height limit")
	cabinet.show_frame(Bridge.decode(fixture()))
	expect(cabinet.screen_texture.get_width() == 2, "game frame reaches monitor texture")
	expect(cabinet.show_lamps["foot 1p up"].emission_enabled, "game frame lights stage")
	expect(not cabinet.show_lamps["start1"].emission_enabled, "inactive game output stays off")
	expect(cabinet.lamp_effects["foot 1p up"].all(func(effect): return effect.visible),
		"active lamp enables its halo and light spill")
	expect(cabinet.lamp_effects["start1"].all(func(effect): return not effect.visible),
		"inactive lamp has no halo or light spill")
	expect(cabinet.printed_finishes.size() == 5, "all original cabinet decals load")
	cabinet.update_lamps({"speaker": 1, "halogen 1": 1})
	expect(cabinet.marquee_material.get_shader_parameter("backlight") == Vector2(1.0, 0.0),
		"left marquee output backlights only the left part of the decal")
	expect(cabinet.lamp_effects["neon_woofer"].size() == 4 and
		cabinet.lamp_effects["neon_woofer"].all(func(effect): return effect.visible),
		"shared speaker output illuminates both rings")
	expect(cabinet.buttons.size() == 4, "coin, start and both menu buttons exist")
	cabinet.waiting()
	expect(cabinet.marquee_material.get_shader_parameter("backlight") == Vector2.ZERO,
		"stale frames clear printed marquee backlighting")
	expect(not cabinet.show_lamps["foot 1p up"].emission_enabled, "stale game clears lamps")
	expect(cabinet.lamp_effects["neon_woofer"].all(func(effect): return not effect.visible),
		"stale game clears the halo and light spill")
	var bridge := Bridge.new()
	bridge.folder = ""
	bridge.set_mask(5)
	expect(bridge.mask == 5 and bridge.counts[0] == 1 and bridge.counts[2] == 1,
		"two arrow buttons can be pressed simultaneously")
	bridge.set_mask(4)
	expect(bridge.counts[2] == 1, "holding an arrow does not retrigger it")
	bridge.set_mask(5)
	expect(bridge.counts[0] == 2, "release and press records a second arrow hit")
	expect(Arcade.desktop_direction(Vector2(0, -1), 0.0).is_equal_approx(Vector3.FORWARD),
		"desktop up arrow walks forward")
	expect(Arcade.desktop_direction(Vector2(0, -1), PI * 0.5).is_equal_approx(Vector3.LEFT),
		"desktop movement follows mouse yaw")
	expect(is_equal_approx(Arcade.desktop_direction(Vector2(1, -1), 0.0).length(), 1.0),
		"desktop diagonal movement stays at walking speed")
	expect(KEY_LEFT not in Arcade.DESKTOP_GAME_KEYS and KEY_A in Arcade.DESKTOP_GAME_KEYS,
		"desktop movement arrows do not trigger MAME steps")
	expect(Room.selection(PackedStringArray(["--room=bedroom"])) == "bedroom", "launcher room option is read")
	expect(Room.selection(PackedStringArray(["--room=unknown"])) == "empty", "unknown rooms fall back to empty")
	for room_name in Room.OPTIONS:
		var room := Room.new()
		root.add_child(room)
		room.build(room_name)
		expect(room.selected == room_name, "room builds: " + room_name)
		match room_name:
			"empty":
				expect(room.props.get_child_count() == 1, "empty room only has the original floor")
			"bedroom":
				expect(room.props.has_node("Desktop computer") and room.props.has_node("Bed and nightstand"),
					"bedroom contains desk and bed")
			"arcade":
				expect(room.props.has_node("Display cabinet -1 0") and room.props.has_node("Display pinball 1"),
					"arcade contains display cabinet and pinball props")
				expect(room.find_children("*", "CollisionObject3D", true, false).is_empty(),
					"decorative arcade machines cannot intercept controller inputs")
			"space":
				expect(room.environment.background_mode == Environment.BG_SKY and room.environment.sky != null,
					"space surrounds the player with a sky")
		room.free()
	if failures == 0:
		print("VR protocol, monitor, lamps and controls passed")
	cabinet.free()
	quit(failures)
