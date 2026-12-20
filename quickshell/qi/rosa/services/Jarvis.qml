pragma Singleton
// YEMI-Shell bridge for rosa's Jarvis voice assistant, which is not imported (owner's choice,
// 2026-12-20: it listens for a wake word and connects to a voice service). Always off, so the
// island never shows a Jarvis activity.
import Quickshell

Singleton {
    readonly property bool active: false
    readonly property string state: "idle"
}
