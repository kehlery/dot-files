local waywall = require("waywall")

local M = {}

local chatting_text = nil
local is_crafting = true
local active_remap = "unpaused"
local remap_waiting = false

local keymap_chatting = { layout = "us", options = "caps:none" }
local keymap_crafting = { layout = "mc", rules = "mc", options = "caps:none" }

local remaps = {
    always = {
        ["MMB"]      = "Backspace",  ["Backspace"]  = "F22",
        ["MB5"]      = "Home",       ["Home"]       = "F22",
        ["LeftMeta"] = "RightShift", ["RightShift"] = "F22",
        ["B"]        = "RightCtrl",  ["RightCtrl"]  = "F22",
        ["Z"]        = "0",          ["0"]          = "F22",
        ["R"]        = "B",
        ["A"]        = "F21",
        ["D"]        = "F20",
        ["T"]        = "F19",
        ["CapsLock"] = "F18",
    },
    unpaused = {
        ["WWW"] = "F3",             ["F3"]          = "F22",
    },
    menu = {
        ["WWW"] = "F17",
    },
}

for key, value in pairs(remaps.always) do
    remaps.unpaused[key] = value
    remaps.menu[key] = value
end

function M.do_keybinds()
    return is_crafting
end

-- Only swap remap tables while the F3 button is up.
local function apply_remaps()
    if remap_waiting then
        return
    end
    remap_waiting = true

    local tries = 0
    while (waywall.get_key("F3") or waywall.get_key("F17")) and tries < 200 do
        waywall.sleep(5)
        tries = tries + 1
    end
    remap_waiting = false

    if is_crafting then
        waywall.set_remaps(remaps[active_remap])
    end
end

function M.change_keymap(state)
    if state.screen == "inworld" and state.inworld == "menu" then
        active_remap = "menu"
    else
        active_remap = "unpaused"
    end

    if not is_crafting then
        return
    end
    apply_remaps()

end

M.toggle_layout = function()
    if is_crafting then
        is_crafting = false

        waywall.set_keymap(keymap_chatting)
        waywall.set_remaps({})

        if not chatting_text then
            chatting_text = waywall.text("layout", {
                x = 10, y = 960,
                color = "#ee4444", size = 5,
            })
        end
    else
        is_crafting = true

        waywall.set_keymap(keymap_crafting)
        waywall.set_remaps(remaps[active_remap])

        if chatting_text then
            chatting_text:close()
            chatting_text = nil
        end
    end
end

return M
