pragma Singleton

import QtQuick

// Stub: agent (Claude Code, Codex) live activity is not part of the first
// island milestone. Same API as latto's Claude service, always empty.
QtObject {
    readonly property var sessions: []
    readonly property var current: null
    readonly property int count: 0
    function elapsedText(ms) { return ""; }
    function tokensText(tokens) { return ""; }
}
