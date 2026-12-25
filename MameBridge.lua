-- Windows MAME and Godot share a private session directory on the same PC.
local session = assert(os.getenv("DDR_VR_SESSION"), "DDR_VR_SESSION is missing")
local machine = manager.machine
local screen
for _, device in pairs(machine.screens) do
    if not screen then screen = device end
end
assert(screen, "MAME game has no screen")

local actions = {"LEFT", "DOWN", "UP", "RIGHT", "COIN", "START", "MENU_LEFT", "MENU_RIGHT"}
local types = {
    P1_JOYSTICK_LEFT="LEFT", P1_JOYSTICK_DOWN="DOWN", P1_JOYSTICK_UP="UP",
    P1_JOYSTICK_RIGHT="RIGHT", COIN1="COIN", START1="START",
    P1_BUTTON2="MENU_LEFT", P1_BUTTON3="MENU_RIGHT"
}
local ioport = machine.ioport
local input_fields = {}
for _, port in pairs(ioport.ports) do
    for _, field in pairs(port.fields) do
        local token = ioport:input_type_to_token(field.type, field.player)
        local action = types[token]
        local name = field.name:lower()
        if field.player == 0 and token:match("^P1_") then
            if name:match("select l") or name:match("menu left") then action = "MENU_LEFT" end
            if name:match("select r") or name:match("menu right") then action = "MENU_RIGHT" end
        end
        if action and field.enabled then input_fields[action] = field end
    end
end
for _, action in ipairs(actions) do
    if not input_fields[action] then print("DDR VR: no MAME field matched " .. action) end
end

local last_input, held, last_seen = 0, 0, -60
local counters, pulse_until, active = {}, {}, {}
local sequence, next_id, output_names = 0, 12345, {}
local frame_paths = {session .. "/frame0.bin", session .. "/frame1.bin"}
local input_path = session .. "/input.txt"

local function read_input()
    local file = io.open(input_path, "rb")
    if not file then return end
    local message = file:read(513) or ""
    file:close()
    if #message > 512 then return end
    local opening, mask_text, counts, closing = message:match("^(%d+) (%d+) ([%d ]+)\n(%d+)\n$")
    if not opening or opening ~= closing then return end
    local id, mask = tonumber(opening), tonumber(mask_text)
    if math.type(id) ~= "integer" or id <= last_input or
        math.type(mask) ~= "integer" or mask < 0 or mask >= (1 << #actions) then return end
    local values = {}
    for text in counts:gmatch("%d+") do
        local value = tonumber(text)
        if math.type(value) ~= "integer" or value < 0 then return end
        values[#values + 1] = value
    end
    if #values ~= #actions then return end
    last_input, held, last_seen = id, mask, sequence
    for index, value in ipairs(values) do
        if value > (counters[index] or 0) then
            pulse_until[index] = sequence + 3
        end
        counters[index] = value
    end
end

local function apply_input()
    read_input()
    for index, action in ipairs(actions) do
        local field = input_fields[action]
        local pressed = sequence - last_seen < 15 and
            ((held & (1 << (index - 1))) ~= 0 or sequence < (pulse_until[index] or 0))
        if field and pressed ~= (active[index] or false) then
            if pressed then field:set_value(1) else field:clear_value() end
            active[index] = pressed
        end
    end
end

local function publish_frame()
    local pixels, width, height = screen:pixels()
    if width < 1 or height < 1 or #pixels ~= width * height * 4 then return end
    local outputs = machine.output
    for id = next_id, next_id + 4095 do
        local name = outputs:id_to_name(id)
        if not name or name == "" then break end
        if not name:match("^ddr_hue_overlay:") and not name:find("[\t\r\n]") then
            output_names[#output_names + 1] = name
        end
        next_id = id + 1
    end
    local lines = {}
    for _, name in ipairs(output_names) do
        lines[#lines + 1] = name .. "\t" .. outputs:get_value(name)
    end
    local lamps = table.concat(lines, "\n")
    local file = io.open(frame_paths[sequence % 2 + 1], "wb")
    if file then
        file:write(string.pack("<c4I4I4I4I4", "DDRV", sequence, width, height, #lamps),
            lamps, pixels, string.pack("<I4", sequence))
        file:close()
    end
end

emu.register_frame_done(function()
    sequence = sequence + 1
    apply_input()
    publish_frame()
end, "frame")
