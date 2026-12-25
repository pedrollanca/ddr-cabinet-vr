local directory = assert(arg[1], "Pass an existing temporary directory")
local fields, held, callback = {}, {}, nil
local tokens = {
    "P1_JOYSTICK_LEFT", "P1_JOYSTICK_DOWN", "P1_JOYSTICK_UP", "P1_JOYSTICK_RIGHT",
    "COIN1", "START1", "P1_BUTTON2", "P1_BUTTON3"
}
for _, token in ipairs(tokens) do
    local key = token
    fields[key] = {
        type = key, player = 0, name = key, enabled = true,
        set_value = function() held[key] = true end,
        clear_value = function() held[key] = false end
    }
end
local names = {"foot 1p up", "ddr_hue_overlay:ignored", "speaker"}
local machine = {
    screens = { main = { pixels = function() return "\1\2\3\4", 1, 1 end } },
    ioport = {
        ports = { controls = { fields = fields } },
        input_type_to_token = function(_, name) return name end
    },
    output = {
        id_to_name = function(_, id) return names[id - 12344] end,
        get_value = function(_, name) return name == "foot 1p up" and 1 or 0 end
    }
}
local env = setmetatable({
    manager = { machine = machine },
    emu = { register_frame_done = function(fn) callback = fn end },
    os = { getenv = function() return directory end }
}, { __index = _G })
assert(loadfile("MameBridge.lua", "t", env))()

local input = directory .. "/input.txt"
local function send(message)
    local stream = assert(io.open(input, "wb"))
    stream:write(message)
    stream:close()
    callback()
end

send("1 5 1 0 1 0 0 0 0 0\n1\n")
assert(held[tokens[1]] and held[tokens[3]], "holds two controls together")
local frame_file = assert(io.open(directory .. "/frame1.bin", "rb"))
local frame = frame_file:read("*a")
frame_file:close()
local magic, sequence, width, height, lamp_bytes = string.unpack("<c4I4I4I4I4", frame)
assert(magic == "DDRV" and sequence == 1 and width == 1 and height == 1)
assert(frame:sub(21, 20 + lamp_bytes) == "foot 1p up\t1\nspeaker\t0")
assert(frame:sub(21 + lamp_bytes, 24 + lamp_bytes) == "\1\2\3\4")
assert(string.unpack("<I4", frame, #frame - 3) == sequence)

send("2 0 1 0 1 0 0 0 0 0\n99\n")
assert(held[tokens[1]] and held[tokens[3]], "ignores incomplete or torn packets")
send("3 99999999999999999999999 1 0 1 0 0 0 0 0\n3\n")
assert(held[tokens[1]] and held[tokens[3]], "ignores numeric overflow")
send(string.rep("9", 600))
assert(held[tokens[1]] and held[tokens[3]], "ignores overlong packets")
send("4 0 1 0 1 0 1 0 0 0\n4\n")
assert(held[tokens[5]], "a short coin tap is held for MAME")
for _ = 1, 3 do callback() end
assert(not held[tokens[5]] and not held[tokens[1]] and not held[tokens[3]], "tap and arrows release")
send("5 8 1 0 1 1 1 0 0 0\n5\n")
assert(held[tokens[4]], "right arrow holds")
for _ = 1, 15 do callback() end
assert(not held[tokens[4]], "timed-out client releases held input")
os.remove(input)
os.remove(directory .. "/frame0.bin")
os.remove(directory .. "/frame1.bin")
print("MAME bridge fixture tests passed.")
