.pragma library
// YEMI-Shell: songs played lately, for the music card's idle face (owner, 2026-12-24: "last played" and
// "recently played"). Plain logic so Node can test it (tests/js/recentmusic.test.js).

var MAX = 4

// A Spotify link from the player's metadata: xesam:url (https://open.spotify.com/track/ID) or the
// track id (/com/spotify/track/ID or spotify:track:ID). "" for anything else.
function spotifyUri(url, trackId) {
    var m = /open\.spotify\.com\/track\/([A-Za-z0-9]+)/.exec(String(url || ""))
        || /spotify[:\/]track[:\/]([A-Za-z0-9]+)/.exec(String(trackId || ""))
        || /^spotify:track:([A-Za-z0-9]+)$/.exec(String(url || ""))
    return m ? "spotify:track:" + m[1] : ""
}

function entry(title, artist, art, player, url, trackId, now) {
    var t = String(title || "").trim()
    if (!t) return null
    var link = spotifyUri(url, trackId)
    if (!link && /^https?:\/\//.test(String(url || ""))) link = String(url)
    return { title: t, artist: String(artist || "").trim(), art: /^(https?|file):\/\//.test(String(art || "")) ? String(art) : "",
             player: String(player || ""), uri: link, t: Math.round(now || 0) }
}

function key(e) { return (e.artist || "").toLowerCase() + "|" + (e.title || "").toLowerCase() }

// The newest first, each song once, at most MAX.
function add(list, e) {
    if (!e) return (list || []).slice()
    var k = key(e)
    var rest = (list || []).filter(function (x) { return x && key(x) !== k })
    return [e].concat(rest).slice(0, MAX)
}

// How to play a song again: in a running Spotify, ask it to open the track; otherwise open the link
// (Spotify starts on it; a web link opens in the browser). [] when there is nothing to open.
function playCommand(e, spotifyRunning) {
    if (!e || !e.uri) return []
    if (e.uri.indexOf("spotify:") === 0 && spotifyRunning) return ["playerctl", "--player=spotify", "open", e.uri]
    return ["xdg-open", e.uri]
}

function subline(e) {
    if (!e) return ""
    return [e.artist, e.player].filter(function (x) { return !!x }).join(" · ")
}
