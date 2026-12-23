pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's LyricsState API on top of the
// shell's own lyrics (modules/island/services/Lyrics.qml: lrclib with the
// search fallback, the Settings "Lyrics" switch, one fetch per track). Lines
// are mapped to their shape ({ t, text }). Word-by-word timing is not carried
// (our parser keeps whole lines), so wordMarkup() highlights whole lines.
import "../island-shelf/LyricsTiming.js" as LyricsTiming
import QtQuick
import Quickshell
import "../../modules/island/services" as IslandSvc

Singleton {
    id: root

    property int watchers: 0
    // Watching also makes the island's lyrics fetch in the Quickintosh style (see Lyrics.watch).
    function watch(on) { watchers = Math.max(0, watchers + (on ? 1 : -1)); IslandSvc.Lyrics.watch(on) }

    readonly property var lines: (IslandSvc.Lyrics.lines || []).map(l => ({ t: l.time, text: l.text }))
    readonly property bool synced: lines.length > 0
    readonly property string status: lines.length > 0 ? "ok"
        : (IslandSvc.Lyrics.request.running || IslandSvc.Lyrics.search.running) ? "loading"
        : IslandSvc.Settings.showLyrics ? "none" : "idle"

    function parseLrc(text) { return LyricsTiming.parseLrc(text) }
    function wordMarkup(line, position) { return LyricsTiming.markup(line, position) }
    function indexAt(pos) {
        if (!root.synced) return -1
        let idx = -1
        for (let i = 0; i < root.lines.length; i++) {
            if (root.lines[i].t <= pos + 0.2) idx = i
            else break
        }
        return idx
    }
}
