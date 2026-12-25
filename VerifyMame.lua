-- Integration fixture. Pass this as MAME's autoboot script via Test-Mame.ps1.
local directory = assert(os.getenv("DDR_VR_PROJECT"))
local session = assert(os.getenv("DDR_VR_SESSION"))
local ports = manager.machine.ioport
local tokens = {"P1_JOYSTICK_LEFT", "P1_JOYSTICK_DOWN", "P1_JOYSTICK_UP",
    "P1_JOYSTICK_RIGHT", "COIN1", "START1", "P1_BUTTON2", "P1_BUTTON3"}
local fields = {}
for _, port in pairs(ports.ports) do
    for _, field in pairs(port.fields) do
        if field.enabled then
            local token = ports:input_type_to_token(field.type, field.player)
            fields[token] = {port, field.mask}
        end
    end
end

local function capture()
    local state = {}
    for index, token in ipairs(tokens) do
        local entry = assert(fields[token], "Test game has no field " .. token)
        state[index] = entry[1]:read() & entry[2]
    end
    return state
end

local count, baseline, pressed = 0, nil, nil
local function write(message)
    local file = assert(io.open(session .. "/input.txt", "wb"))
    file:write(message)
    file:close()
end

emu.register_frame_done(function()
    count = count + 1
    if count == 100 then
        baseline = capture()
        write("1 255 1 1 1 1 1 1 1 1\n1\n")
    elseif count == 107 then
        pressed = capture()
        for index, token in ipairs(tokens) do
            assert(pressed[index] ~= baseline[index], "Input did not reach MAME: " .. token)
        end
    elseif count == 125 then
        local released = capture()
        for index, token in ipairs(tokens) do
            assert(released[index] == baseline[index], "Input stuck after timeout: " .. token)
        end
        print("DDR VR MAME INPUT PASS")
    end
end, "frame")
dofile(directory .. "/MameBridge.lua")
