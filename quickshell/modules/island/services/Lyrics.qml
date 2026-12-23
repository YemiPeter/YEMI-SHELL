pragma Singleton

import QtQuick
import Quickshell.Io
import "../lib/lyrics.js" as LyricsLib

// Synced lyrics for the current track from lrclib.net. The track title, artist,
// album and duration are sent to that service; disable with showLyrics=false.
QtObject {
    id: root

    // [{ time: seconds, text }], sorted by time
    property var lines: []

    // Index of the line being sung, or -1 before the first line.
    readonly property int currentIndex: {
        let index = -1;
        for (let i = 0; i < lines.length && lines[i].time <= Media.position; i++)
            index = i;
        return index;
    }

    readonly property string currentText: currentIndex >= 0 ? lines[currentIndex].text : ""

    // Cards outside the island bar style that show lyrics (the Quickintosh media card and lyrics page,
    // the NotchBar music card, via qi/services/LyricsState.qml) watch while they are open, so lyrics
    // are fetched in the Quickintosh style too (owner, 2026-12-23: they never came there).
    property int watchers: 0
    property string fetchedKey: ""
    readonly property string trackKey: Media.artist + "\n" + Media.title
    function watch(on) {
        watchers = Math.max(0, watchers + (on ? 1 : -1));
        if (on && watchers === 1 && (fetchedKey !== trackKey || !lines.length))
            fetch();
    }

    function fetch() {
        lines = [];
        fetchedKey = "";
        if ((!IslandState.live && watchers === 0) || !Settings.showLyrics || !Media.title || !Media.artist)
            return;
        fetchedKey = trackKey;

        const params = [
            "track_name=" + encodeURIComponent(Media.title),
            "artist_name=" + encodeURIComponent(Media.artist),
            "album_name=" + encodeURIComponent(Media.album),
            "duration=" + Math.round(Media.length)
        ];
        // A new track replaces any request still in flight.
        request.running = false;
        search.running = false;
        request.command = ["curl", "-sf", "--max-time", "8", "https://lrclib.net/api/get?" + params.join("&")];
        // lrclib's exact lookup wants the length within ~2 s; Spotify's often
        // differs, so a miss falls back to a search (lib/lyrics.js).
        search.command = ["curl", "-sf", "--max-time", "8", "https://lrclib.net/api/search?"
            + params.slice(0, 2).join("&")];
        request.running = true;
    }

    function parse(synced) {
        const parsed = [];
        for (const line of synced.split("\n")) {
            const match = /^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/.exec(line.trim());
            if (match)
                parsed.push({ time: Number(match[1]) * 60 + Number(match[2]), text: match[3] });
        }
        return parsed;
    }

    property Process request: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                let synced = "";
                try {
                    synced = JSON.parse(this.text).syncedLyrics || "";
                } catch (error) {
                    // 404 (no exact match) or offline.
                }
                if (synced)
                    root.lines = root.parse(synced);
                else
                    search.running = true;
            }
        }
    }

    property Process search: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                let results = [];
                try {
                    results = JSON.parse(this.text);
                } catch (error) {
                    // offline: no lyrics for this track.
                }
                const synced = LyricsLib.pickSynced(results, Media.length);
                root.lines = synced ? root.parse(synced) : [];
            }
        }
    }

    property Connections trackWatch: Connections {
        target: Media
        function onTitleChanged() { root.fetch(); }
        function onArtistChanged() { root.fetch(); }
    }
    // The song already playing when the island starts (shell start, or a
    // switch to island style) changed title before fetch() was allowed: fetch
    // it now.
    // The media card's lyrics button: on fetches for the current song, off
    // clears (fetch() returns early with no lines).
    property Connections switchWatch: Connections {
        target: Settings
        function onShowLyricsChanged() { root.fetch(); }
    }
    property Connections liveWatch: Connections {
        target: IslandState
        function onLiveChanged() { if (IslandState.live) root.fetch(); }
    }
}
