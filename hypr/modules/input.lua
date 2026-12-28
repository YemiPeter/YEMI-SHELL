-- ═════════════════════════════════════════════════════════════════════════════
-- Input + cursor
-- ═════════════════════════════════════════════════════════════════════════════
-- Converted from the hyprlang `input { }` / `cursor { }` blocks.

hl.config({
    input = {
        kb_layout          = "us",
        follow_mouse       = 1,
        sensitivity        = 0,
        accel_profile      = "adaptive",
        repeat_rate        = 40,
        repeat_delay       = 400,
        numlock_by_default = false,

        touchpad = {
            natural_scroll = false,
        },
    },

    cursor = {
        no_hardware_cursors = true,
        -- Never move the pointer by itself: not when the bar, Alt+Tab or a
        -- key focuses a window (owner, 2026-12-28).
        no_warps            = true,
    },
})

