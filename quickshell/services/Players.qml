pragma Singleton

import Quickshell
import Quickshell.Services.Mpris
import QtQuick

/**
 * The one definition of "the active media player", used by the media keys
 * (Ipc.qml mpris target) and the visualizer (CavaService). The pill's Media
 * card applies the same rule (Media.qml), so the keys control the player you
 * see.
 *
 * Order: a playing player, else one that is paused with a track, else any
 * controllable one, else the first. The internal skwd-music endpoint and the
 * playerctld proxy are never chosen, and a browser exposing an empty MPRIS endpoint cannot shadow a paused
 * player that still has a track.
 *
 * `active` is a plain binding: it re-evaluates when the player list or any
 * player's isPlaying / canControl / trackTitle changes, so no polling is needed.
 */
Singleton {
    id: root

    readonly property var list: Mpris.players.values
    readonly property var active: pick(list)

    /// Endpoints that are never a real player: skwd's internal one, and the
    /// playerctld proxy (it mirrors whichever player is active, so it would
    /// shadow the real one in the list).
    function ignored(p) {
        return p.identity === "skwd-music" || p.identity === "playerctld";
    }

    /// Pure: choose the active player from a list of MPRIS players.
    function pick(players) {
        var cand = (players || []).filter(function (p) { return p && !root.ignored(p); });
        if (cand.length === 0)
            return null;
        var withTrack = null;
        var controllable = null;
        for (var i = 0; i < cand.length; i++) {
            var p = cand[i];
            if (p.isPlaying)
                return p;
            if (!withTrack && p.canControl && p.trackTitle && p.trackTitle.length > 0)
                withTrack = p;
            if (!controllable && p.canControl)
                controllable = p;
        }
        return withTrack ? withTrack : (controllable ? controllable : cand[0]);
    }

    function getIdentity(player: var): string {
        return player?.identity ?? "Unknown";
    }
}
