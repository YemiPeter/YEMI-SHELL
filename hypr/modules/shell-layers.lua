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

-- Rosa's island (namespace qs-island, quickshell/qi/rosa/overlays/IslandWindow.qml): frosted
-- glass when Flags.islandGlass is on (its body is 55% see-through then). ignore_alpha keeps the
-- blur to the body and off its faint edges.
hl.layer_rule({
    name         = "rosa-island-blur",
    match        = { namespace = "qs-island" },
    blur         = true,
    ignore_alpha = 0.3,
})

-- Mac style (Quickintosh) panels: simple Hyprland frost. They paint a see-through fill (their plain
-- mode, appearance.blurSurfaceAlpha) and Hyprland blurs behind it. ignore_alpha keeps the blur on the
-- panel body and off its soft shadow. The menu bar and dock have their own rules (rules.lua
-- "blur-quickshell", "island-dock-blur" above).
hl.layer_rule({
    name         = "quickintosh-glass",
    match        = { namespace = "^(quickshell:(applemenu|globalmenu|statusmenu|cc|notifcenter|notifpopup|spotlight|ai|power|about|osd|btbattery|batteryosd|switcher|reload-popup)|quickintosh:(notification-banners|widget-gallery|widget-editor|control-gallery|workspace-overview))$" },
    blur         = true,
    ignore_alpha = 0.2,
})
