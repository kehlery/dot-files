local waywall = require("waywall")
local helpers = require("waywall.helpers")

local M = {}

local home = os.getenv("HOME")

-- Directory holding this config (dot.png, overlay.png, ninjabrain-bot.jar).
M.config_dir = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/waywall"
M.home = home

-- True if a process matching `pattern` (pgrep -f) is already running.
-- Wrap the first character in brackets (e.g. "[k]eymapper") so the shell
-- running pgrep does not match its own command line.
M.is_running = function(pattern)
    local handle = io.popen("pgrep -f -u \"$(id -u)\" '" .. pattern .. "' >/dev/null 2>&1 && echo yes")
    if not handle then
        return false
    end
    local out = handle:read("*a")
    handle:close()
    return out:match("yes") ~= nil
end

-- Start `cmd` unless a process matching `pattern` is already running.
-- Config reloads re-run the "load" listener with fresh Lua state, so a
-- local flag is not enough to stop a second launch.
M.exec_once = function(cmd, pattern)
    if not M.is_running(pattern) then
        waywall.exec(cmd)
    end
end

M.file_exists = function(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

-- Set by the resolution keybinds so images can tell which key activated a
-- shared resolution (H and Shift+Alt both use 320x16384).
M.eye_overlay_enabled = false

-- Like helpers.res_image, but the image is only shown while `should_show()`
-- returns true.
M.res_image_if = function(path, options, width, height, should_show)
    local image = nil

    waywall.listen("resolution", function()
        local active_width, active_height = waywall.active_res()

        if active_width == width and active_height == height and should_show() then
            if not image then
                image = waywall.image(path, options)
            end
        elseif image then
            image:close()
            image = nil
        end
    end)
end

M.ref_res_mirror = function(options, width, height)
    local mirror = nil

    local function enable()
        if mirror then
            return
        end

        mirror = waywall.mirror(options)
    end

    local function disable()
        if not mirror then
            return
        end

        mirror:close()
        mirror = nil
    end

    waywall.listen("resolution", function()
        local active_width, active_height = waywall.active_res()

        if active_width == width and active_height == height then
            enable()
        else
            disable()
        end
    end)

    return function()
        local active_width, active_height = waywall.active_res()

        if active_width == width and active_height == height then
            if mirror then
                disable()
            else
                enable()
            end
        end
    end
end

function M.make_res(width, height, sensitivity, require_unpaused, ignore_f3, keep_resolution_in_menus)
    local toggle = helpers.toggle_res(width, height, sensitivity)

    return function()
        -- if waywall.get_key("F3") and not ignore_f3 then
        --     return false
        -- end

        local state = waywall.state()
        local active_width, active_height = waywall.active_res()
        local allowed = not require_unpaused
            or (state.screen == "inworld" and state.inworld == "unpaused")

        if allowed then
            toggle()
            return true
        end

        if (active_width ~= 0 or active_height ~= 0) and not keep_resolution_in_menus then
            waywall.set_resolution(0, 0)
            waywall.set_sensitivity(0)
            return true
        end

        return false
    end
end

return M
