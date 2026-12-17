pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property bool micActive: false
    property bool screenSharing: false
}
