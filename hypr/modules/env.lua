-- ═════════════════════════════════════════════════════════════════════════════
-- Environment variables
-- ═════════════════════════════════════════════════════════════════════════════
-- Converted from hyprlang:
--   env = KEY,VALUE   ->   hl.env("KEY", "VALUE")
--
-- Values MUST stay quoted strings. An unquoted value is read as a Lua global
-- (e.g. Adwaita -> nil) and a bare number is not a string; either one makes
-- this module error out, and since env is the FIRST require() in
-- hyprland.lua, that aborts the entire entrypoint (no binds/rules/autostart).

hl.env("XCURSOR_THEME",       "Adwaita")
hl.env("XCURSOR_SIZE",        "12")
hl.env("HYPRCURSOR_SIZE",     "12")
hl.env("QT_QPA_PLATFORMTHEME", "kde")

-- RICE_HOME is NOT set here. It is exported portably by environment.d/rice.conf
-- (/home/yemi/.config) and fish/config.fish; install.sh ensure_rice_home()
-- regenerates it on fresh installs. Quickshell falls back to $HOME/.config when
-- RICE_HOME is unset, so the shell works either way.

