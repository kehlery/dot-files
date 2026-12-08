local waywall = require("waywall")
local keyboard = require("keyboard")

local M = {}

-- True once K has been sent for the current world generation.
local generating_k_sent = false

local function keymapper_send(state)
    if state.screen == "generating" then
        -- Send K only once per generation, and send nothing else while generating.
        if not generating_k_sent then
            generating_k_sent = true
            waywall.exec("keymapperctl --output K")
        end
        return
    end

    -- Generation is over once we leave the generating/waiting screens.
    if state.screen ~= "waiting" then
        generating_k_sent = false
    end

    if state.screen == "inworld" and state.inworld ~= "paused" then
        waywall.exec("keymapperctl --output F24")
    else
        waywall.exec("keymapperctl --output F8")
    end
end

M.state_checker = function()
	local prev_state = waywall.state()

	return function()
		local new_state = waywall.state()

		if
			new_state.screen == "inworld"
			and new_state.screen == prev_state.screen
			and new_state.inworld == prev_state.inworld
		then
			return
		end

		prev_state = new_state
        keyboard.change_keymap(new_state)
        keymapper_send(new_state)

	end
end

return M
