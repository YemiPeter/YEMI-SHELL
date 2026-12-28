-- ═════════════════════════════════════════════════════════════════════════════
-- Layer rules for YEMI-Shell surfaces that animate themselves in QML.
-- ═════════════════════════════════════════════════════════════════════════════
-- Kept apart from rules.lua so shell surfaces can be added without touching
-- the user's own window rules.
--
-- Island launcher and wallpaper picker (namespace quickshell:launcher,
-- quickshell/modules/island/launcher/LauncherWindow.qml): full-screen, opened
-- with a macOS Launchpad style fade and settle in QML. The global layersIn
-- animation (bounce + slide, general.lua) would slide and bounce the whole
-- surface in on top of that, the "wobble at the top"; `animation fade`
-- replaces it, the same fix the Alt+Tab overlay uses (rules.lua).
hl.layer_rule({
    name         = "island-launcher-blur",
    match        = { namespace = "quickshell:launcher" },
    blur         = true,
    ignore_alpha = 0,
})
hl.layer_rule({
    name      = "island-launcher-anim",
    match     = { namespace = "quickshell:launcher" },
    animation = "fade",
})

-- Island dock (namespace quickshell:dock, quickshell/modules/island/dock/):
-- frosted like the island, and it slides itself in and out in QML when it
-- auto-hides, so Hyprland only fades it instead of its bounce+slide.
hl.layer_rule({
    name         = "island-dock-blur",
    match        = { namespace = "quickshell:dock" },
    blur         = true,
    ignore_alpha = 0,
})
hl.layer_rule({
    name      = "island-dock-anim",
    match     = { namespace = "quickshell:dock" },
    animation = "fade",
})

-- Settings window (class org.yemishell.Settings, quickshell/qi-settings.qml, Quickintosh's
-- Settings app): a floating, centred window like macOS System Settings, at its own size
-- (760×680, SettingsWindow.qml) instead of being tiled.
hl.window_rule({
    name  = "yemi-settings-float",
    match = { class = "org.yemishell.Settings" },
    float = true,
})
hl.window_rule({
    name  = "yemi-settings-size",
    match = { class = "org.yemishell.Settings" },
    size  = { 760, 680 },
})
hl.window_rule({
    name   = "yemi-settings-center",
    match  = { class = "org.yemishell.Settings" },
    center = true,
})

-- Rosa's island dashboard (namespace quickintosh-island-dashboard, quickshell/qi/rosa/overlays/
-- IslandDashboard.qml): the island grows into it in QML, one black shape out of the notch. The
-- global layersIn (bounce + slide) made it pop up over the notch instead; no animation at all here,
-- the QML morph is the only motion.
hl.layer_rule({
    name    = "qi-dashboard-anim",
    match   = { namespace = "quickintosh-island-dashboard" },
    no_anim = true,
})

-- The side volume / brightness pill (owner, 2026-12-24) slides in on its own; no compositor pop-in.
hl.layer_rule({
    name    = "yemi-side-pill-anim",
    match   = { namespace = "yemi-side-pill" },
    no_anim = true,
})

-- The bar's controls panel (owner, 2026-12-28; quickshell/qi/yemi/barpanel/) pops open from its button on its own.
hl.layer_rule({
    name    = "yemi-bar-controls-anim",
    match   = { namespace = "yemi-bar-controls" },
    no_anim = true,
})

-- The island's Colour picker and Screen record's area mode (owner, 2026-12-26: "it takes extremely long for the overlay to
-- appear"): slurp's area selector (namespace selection) and hyprpicker show at once, without the global
-- layersIn bounce + slide.
for _, ns in ipairs({ "selection", "hyprpicker" }) do
    hl.layer_rule({
        name    = "yemi-capture-anim-" .. ns,
        match   = { namespace = ns },
        no_anim = true,
    })
end
