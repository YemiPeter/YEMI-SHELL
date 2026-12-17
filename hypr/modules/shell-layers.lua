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
