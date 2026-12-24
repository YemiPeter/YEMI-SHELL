pragma Singleton
// YEMI-Shell: songs played lately, for the music card's idle face ("last played" and "recently played",
// owner, 2026-12-24). A song counts once it has played for a few seconds; the newest four are kept in
// ~/.local/state/yemi-shell/music-recent.json, so they survive a restart. play(entry) plays one again
// (Spotify opens the track; a web link opens in the browser).
import QtQuick
import Quickshell
import Quickshell.Io
import "recentmusic.js" as RM

Singleton {
    id: root
    property var list: []
    readonly property var last: list.length ? list[0] : null

    readonly property var player: Players.active
    readonly property bool playing: !!player && player.isPlaying
    readonly property string songKey: player ? (player.trackTitle || "") + "|" + (player.trackArtist || "") : ""
    readonly property bool spotifyRunning: Players.list.some(p => p && /spotify/i.test((p.identity || "") + " " + (p.dbusName || "")))

    onSongKeyChanged: settle.restart()
    onPlayingChanged: if (playing) settle.restart()

    // Count a song after it has played a moment (skipping through does not fill the list).
    Timer {
        id: settle
        interval: 4000
        onTriggered: {
            const p = root.player;
            if (!p || !p.isPlaying) return;
            const md = p.metadata || {};
            const e = RM.entry(p.trackTitle, p.trackArtist, p.trackArtUrl, p.identity,
                               String(md["xesam:url"] || ""), String(md["mpris:trackid"] || ""), Date.now() / 1000);
            if (!e) return;
            const next = RM.add(root.list, e);
            if (JSON.stringify(next) === JSON.stringify(root.list)) return;
            root.list = next;
            file.setText(JSON.stringify({ recent: next }, null, 1));
        }
    }

    function play(e) {
        const cmd = RM.playCommand(e, root.spotifyRunning);
        if (cmd.length) Quickshell.execDetached(cmd);
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/yemi-shell/music-recent.json"
        atomicWrites: true
        printErrors: false
        onLoaded: { try { root.list = (JSON.parse(text()).recent || []).slice(0, RM.MAX) } catch (e) { root.list = [] } }
    }
}
