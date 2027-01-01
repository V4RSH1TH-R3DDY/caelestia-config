return function(owner, duration)
    assert(not cleaning_mode_stop, "Cleaning Mode is already active")

    local keyboards = {}
    local function find_keyboards()
        local names = {}
        for _, device in ipairs(hl.get_devices()) do
            if device.type == "keyboard" then
                names[#names + 1] = device.name
            end
        end
        return names
    end

    local connected = find_keyboards()
    assert(#connected > 0, "Hyprland found no keyboards")

    local function disable_keyboards(names)
        for _, name in ipairs(names) do
            if not keyboards[name] then
                keyboards[name] = true
                hl.device({ name = name, enabled = false })
            end
        end
    end

    local hotplug_timer
    local function stop(requester)
        if requester ~= owner or cleaning_mode_stop ~= stop then
            return
        end

        -- The desktop configuration enables every keyboard by default.
        for name in pairs(keyboards) do
            hl.device({ name = name, enabled = true })
        end
        hotplug_timer:set_enabled(false)
        cleaning_mode_stop = nil
    end

    -- The compositor restores input even if the dialog or launcher is killed.
    hl.timer(function() stop(owner) end, { timeout = duration * 1000, type = "oneshot" })
    hotplug_timer = hl.timer(function()
        disable_keyboards(find_keyboards())
    end, { timeout = 250, type = "repeat" })

    cleaning_mode_stop = stop
    disable_keyboards(connected)
end
