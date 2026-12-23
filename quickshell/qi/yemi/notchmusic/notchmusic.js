.pragma library
// YEMI-Shell: the island's music card, Droppy style (owner's pick, 2026-12-23; docs/ISLAND-DESIGN-REFS.md).
// Cover, title with the lyrics key, artist, bars; times either side of the line; previous, play, next,
// output. The output key opens the volume and the speakers under the card; the lyrics key opens a panel
// beside it. Plain logic here so Node can test it (tests/js/notchmusic.test.js).

var CARD_W = 376        // the card itself; with the padding exactly the Quickintosh player's 420 x 162 (owner)
var CARD_H = 118
var CARD_SQ = 210      // the card squeezed beside the lyrics (title cut, output hidden)
var LYRICS_W = 290      // the lyrics panel beside it (with the divider)
var OUTPUT_ROW = 40     // one speaker in the list under the card
var VOLUME_ROW = 34     // the volume line above the speakers
var MAX_ROWS = 4        // speakers shown at once; more scroll
var PAD = 22            // rosa's page padding on each side (IslandDashboard: body - 44)

function size(u, outputsOpen, lyricsOpen, outputCount) {
    var k = u > 0 ? u : 1
    // Lyrics and the speaker list never show together: the lyrics squeeze the card and hide its output key.
    var w = (lyricsOpen ? CARD_SQ + LYRICS_W : CARD_W) + 2 * PAD
    var extra = outputsOpen && !lyricsOpen ? VOLUME_ROW + outputRows(outputCount) * OUTPUT_ROW : 0
    var h = CARD_H + extra + 2 * PAD
    return { width: Math.round(w * k), height: Math.round(h * k) }
}

// Speaker rows shown: at least one (the "no speakers" line), at most MAX_ROWS (the rest scroll).
function outputRows(count) { return Math.max(1, Math.min(MAX_ROWS, count || 0)) }

// Nothing to show: no player, or a player with no song that is not playing.
function isIdle(hasPlayer, title, playing) { return !hasPlayer || (!String(title || "").trim() && !playing) }

function idleHint(identity) {
    var who = String(identity || "").trim()
    return who ? who + " is open. Play something to see it here." : "Play music in Spotify or your browser to see it here."
}

// The title scroll: how far a long title moves, and how long that takes (about 40 px a second, never rushed).
function scrollDistance(textWidth, boxWidth) { return Math.max(0, Math.ceil((textWidth || 0) - (boxWidth || 0))) }
function scrollMs(distance) { return Math.max(900, Math.round((distance || 0) * 25)) }

function timeText(sec) {
    var n = Math.max(0, Math.floor(sec || 0))
    return Math.floor(n / 60) + ":" + String(n % 60).padStart(2, "0")
}

function remainText(pos, len) {
    if (!(len > 0)) return "--:--"
    return "-" + timeText(Math.max(0, len - Math.floor(pos || 0)))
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
