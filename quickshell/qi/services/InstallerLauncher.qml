pragma Singleton
// YEMI-Shell bridge for Quickintosh's InstallerLauncher. Theirs starts their installer, which
// installs packages as root; YEMI-Shell has its own installer (install.sh), so the menu item
// that used it opens the Settings window's About page instead.
import Quickshell
import QtQuick

Singleton {
    function open(page) { SettingsLauncher.open("about") }
}
