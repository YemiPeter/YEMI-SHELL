pragma Singleton
// YEMI-Shell bridge for Quickintosh's WindowManager. Theirs installs a window manager into the
// live Hyprland session when it loads (its minimize.lua); YEMI-Shell keeps its own
// Hyprland setup, so only the mode their window controls read is kept: windows are tiled.
import Quickshell

Singleton {
    readonly property string mode: 'tiled'
}
