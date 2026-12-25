class_name ArcadeBridge
extends RefCounted

const ACTIONS := ["left", "down", "up", "right", "coin", "start", "menu_left", "menu_right"]
const MAX_FRAME := 16 * 1024 * 1024

var folder := OS.get_environment("DDR_VR_SESSION")
var sequence := 0
var mask := 0
var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var last_written := 0
var input_dirty := false

static func decode(data: PackedByteArray) -> Dictionary:
	if data.size() < 24 or data.slice(0, 4).get_string_from_ascii() != "DDRV":
		return {}
	var id := data.decode_u32(4)
	var width := data.decode_u32(8)
	var height := data.decode_u32(12)
	var lamp_size := data.decode_u32(16)
	if id == 0 or width < 1 or width > 2048 or height < 1 or height > 2048 or lamp_size > 65536:
		return {}
	var end := 20 + lamp_size + width * height * 4
	if data.size() != end + 4 or data.decode_u32(end) != id:
		return {}
	var lamps := {}
	for line in data.slice(20, 20 + lamp_size).get_string_from_utf8().split("\n", false):
		var fields := line.split("\t", true, 1)
		if fields.size() == 2 and fields[1].is_valid_int():
			lamps[fields[0]] = fields[1].to_int()
	return {"id": id, "width": width, "height": height, "lamps": lamps,
		"pixels": data.slice(20 + lamp_size, end)}

func read_frame(previous_id: int) -> Dictionary:
	if folder.is_empty():
		return {}
	var latest := {}
	for slot in range(2):
		var file := FileAccess.open(folder.path_join("frame%d.bin" % slot), FileAccess.READ)
		if file == null or file.get_length() < 24 or file.get_length() > MAX_FRAME:
			continue
		file.seek(4)
		if file.get_32() <= previous_id:
			continue
		file.seek(0)
		var frame := decode(file.get_buffer(file.get_length()))
		if not frame.is_empty() and frame.id > previous_id:
			latest = frame
			previous_id = frame.id
	return latest

func set_mask(next_mask: int) -> void:
	if next_mask == mask:
		return
	for index in range(ACTIONS.size()):
		var bit := 1 << index
		if (next_mask & bit) != 0 and (mask & bit) == 0:
			counts[index] += 1
	mask = next_mask
	input_dirty = true
	write_input()

func write_input() -> void:
	if folder.is_empty():
		return
	var now := Time.get_ticks_msec()
	if not input_dirty and now - last_written < 45:
		return
	var file := FileAccess.open(folder.path_join("input.txt"), FileAccess.WRITE)
	if file == null:
		return
	sequence += 1
	var encoded := PackedStringArray()
	for count in counts:
		encoded.append(str(count))
	file.store_string("%d %d %s\n%d\n" % [sequence, mask, " ".join(encoded), sequence])
	file.close()
	last_written = now
	input_dirty = false
