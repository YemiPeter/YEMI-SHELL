.pragma library
// YEMI-Shell: the island's music card, Droppy style (owner's pick, 2026-12-23; docs/ISLAND-DESIGN-REFS.md).
// Cover, title with the lyrics key, artist, bars; times either side of the line; star, previous, play,
// next, output. The output key opens a list of speakers under the card; the lyrics key opens a panel
// beside it. Plain logic here so Node can test it (tests/js/notchmusic.test.js).

var CARD_W = 400        // the card itself; with the padding 444 x 172 (owner: the Quickintosh player's 420 x 162, a little roomier)
var CARD_H = 128
var CARD_SQ = 210      // the card squeezed beside the lyrics (title cut, star and output hidden)
var LYRICS_W = 290      // the lyrics panel beside it (with the divider)
var OUTPUT_ROW = 40     // one speaker in the list under the card
var PAD = 22            // rosa's page padding on each side (IslandDashboard: body - 44)

function size(u, outputsOpen, lyricsOpen, outputCount) {
    var k = u > 0 ? u : 1
    // Lyrics and the speaker list never show together: the lyrics squeeze the card and hide its output key.
    var w = (lyricsOpen ? CARD_SQ + LYRICS_W : CARD_W) + 2 * PAD
    var rows = outputsOpen && !lyricsOpen ? Math.max(1, Math.min(4, outputCount || 0)) : 0
    var h = CARD_H + rows * OUTPUT_ROW + 2 * PAD
    return { width: Math.round(w * k), height: Math.round(h * k) }
}

function timeText(sec) {
    var n = Math.max(0, Math.floor(sec || 0))
    return Math.floor(n / 60) + ":" + String(n % 60).padStart(2, "0")
}

function remainText(pos, len) {
    if (!(len > 0)) return "--:--"
    return "-" + timeText(Math.max(0, len - Math.floor(pos || 0)))
}

// Favourites (the star): our own list, kept by the card; players have no common "like".
function favKey(title, artist) {
    var t = String(title || "").trim().toLowerCase()
    if (!t) return ""
    return String(artist || "").trim().toLowerCase() + "|" + t
}
function isFav(list, key) { return !!key && (list || []).indexOf(key) >= 0 }
function toggleFav(list, key) {
    var l = (list || []).slice()
    if (!key) return l
    var i = l.indexOf(key)
    if (i >= 0) l.splice(i, 1); else l.push(key)
    return l
}

function sinkName(node) {
    if (!node) return ""
    return node.description || node.nickname || node.name || ""
}

// Speakers and headphones: Pipewire sinks that are devices (not app streams), the default first.
function outputs(nodes, current) {
    var list = (nodes || []).filter(function (n) {
        return n && !n.isStream && n.isSink && n.audio && !/^(input|output)\.qi-send-/.test(n.name || "")
    })
    return list.sort(function (a, b) { return (b === current) - (a === current) })
}

function lyricIndex(lines, synced, pos) {
    var index = -1
    if (!synced) return index
    for (var i = 0; i < (lines || []).length; i++) {
        if (lines[i].t <= pos + 0.1) index = i; else break
    }
    return index
}

// The lyrics panel: one big line in the middle, the ones around it fading with distance.
function lineOpacity(index, current) {
    if (current < 0) return index === 0 ? 1 : 0.35
    var d = Math.abs(index - current)
    return d === 0 ? 1 : d === 1 ? 0.35 : d === 2 ? 0.15 : 0
}

var RADIUS = 32         // the corners, as the Quickintosh player (rosa's own rule rounds up to 52)
