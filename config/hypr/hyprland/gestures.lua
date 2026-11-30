local vars = require("variables")
local fn   = require("utils.functions")

hl.config({
    gestures = {
        workspace_swipe_distance                 = 700,
        workspace_swipe_cancel_ratio             = 0.15,
        workspace_swipe_min_speed_to_force       = 5,
        workspace_swipe_direction_lock           = true,
        workspace_swipe_direction_lock_threshold = 10,
        workspace_swipe_create_new               = true,
    },
})

hl.gesture({ fingers = vars.workspaceSwipeFingers, direction = "horizontal", action = "workspace" })
local hasHyprexpo = false
for _, plugin in ipairs(hl.get_loaded_plugins()) do
    if plugin.name == "hyprexpo" then
        hasHyprexpo = true
        break
    end
end

if hasHyprexpo then
    hl.config({
        plugin = {
            hyprexpo = {
                dynamic_grid = 1,
                fill_gaps = 0,
                gaps_in = 32,
                gaps_out = 64,
                bg_col = "rgb(0a0a0a)",
                tile_rounding = 7,
                border_width = 1,
                border_color = "rgb(2d2d2d)",
                border_color_current = "rgb(ff5d60)",
                border_color_focus = "rgb(ff5d60)",
                border_color_hover = "rgb(878787)",
                label_font_family = "IBM Plex Sans",
                label_font_size = 13,
                label_position = "top-left",
                label_offset_x = 8,
                label_offset_y = 8,
                label_bg_shape = "square",
            },
        },
    })

    hl.plugin.hyprexpo.gesture({ fingers = 3, direction = "up", action = "expo" })
    hl.plugin.hyprexpo.gesture({ fingers = 3, direction = "down", action = "cancel" })
else
    hl.gesture({ fingers = vars.gestureFingers, direction = "up", action = "special", workspace_name = "special" })
    hl.gesture({ fingers = vars.gestureFingers, direction = "down", action = fn.toggle("specialws") })
end
hl.gesture({
    fingers   = vars.gestureFingersMore,
    direction = "down",
    action    = function()
        hl.exec_cmd(vars.sleepGestureCmd)
    end,
})
