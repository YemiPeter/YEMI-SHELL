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

var IDLE_EXTRA = 50     // the idle card is taller: the record, the controls, and the songs played lately

// Layout B (owner, 2026-12-25, the island's one design): a square artwork card beside the player card,
// both lifted on the grey island. IN: the player's content sits this far inside its card. ART: the
// artwork card's side (the player card's height). CTRL_W: the player's content width beside the art.
var IN = 12;
var GAP = 10;
var ART = CARD_H + 2 * IN;
var CTRL_W = 300;

function size(u, outputsOpen, lyricsOpen, outputCount, idle) {
    var k = u > 0 ? u : 1
    var card = CARD_H + 2 * IN
    // nothing playing: the record on one card (no artwork card)
    if (idle) return { width: Math.round((CARD_W + 2 * IN + 2 * PAD) * k), height: Math.round((card + IDLE_EXTRA + 2 * PAD) * k) }
    // Lyrics and the speaker list never show together: the lyrics squeeze the player and the artwork card
    // steps aside for them.
    var w = (lyricsOpen ? CARD_SQ + 2 * IN + LYRICS_W : ART + GAP + CTRL_W + 2 * IN) + 2 * PAD
    var extra = outputsOpen && !lyricsOpen ? VOLUME_ROW + outputRows(outputCount) * OUTPUT_ROW : 0
    var h = card + extra + 2 * PAD
    return { width: Math.round(w * k), height: Math.round(h * k) }
}

// Speaker rows shown: at least one (the "no speakers" line), at most MAX_ROWS (the rest scroll).
function outputRows(count) { return Math.max(1, Math.min(MAX_ROWS, count || 0)) }

// Nothing to show: no player, or a player with no song that is not playing.
function isIdle(hasPlayer, title, playing) { return !hasPlayer || (!String(title || "").trim() && !playing) }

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

// Looks for the idle card's record and keys (owner, 2026-12-24: 3D now; clay or glass to pick later).
// key: the round keys (top and bottom of the face, the rim light, the shadow); main: the play key;
// record: the record's face; halo: how strong the breathing ring gets.
var LOOKS = {
    depth: { key: { top: "#3a3a40", bottom: "#1b1b1f", rim: "#55ffffff", shadow: "#a0000000", ink: "#f2f2f5" },
             main: { top: "#ffffff", bottom: "#c9c9cf", rim: "#ffffffff", shadow: "#b0000000", ink: "#141416" },
             record: { top: "#26262b", bottom: "#0c0c0e", groove: "#2c2c31", sheen: "#22ffffff" },
             shadowY: 3, halo: 0.32, radius: 0.5 },
    clay:  { key: { top: "#4a4a56", bottom: "#33333d", rim: "#40ffffff", shadow: "#80000000", ink: "#f5f5ff" },
             main: { top: "#f0eefe", bottom: "#cfcaf2", rim: "#ffffffff", shadow: "#90000000", ink: "#2b2650" },
             record: { top: "#3a3a46", bottom: "#24242c", groove: "#44444f", sheen: "#30ffffff" },
             shadowY: 5, halo: 0.26, radius: 0.5 },
    glass: { key: { top: "#26ffffff", bottom: "#0dffffff", rim: "#4dffffff", shadow: "#40000000", ink: "#ffffff" },
             main: { top: "#59ffffff", bottom: "#26ffffff", rim: "#80ffffff", shadow: "#50000000", ink: "#ffffff" },
             record: { top: "#1fffffff", bottom: "#08ffffff", groove: "#26ffffff", sheen: "#33ffffff" },
             shadowY: 2, halo: 0.4, radius: 0.5 }
}

function look(name) { return LOOKS[name] || LOOKS.depth }

// ---- switch between players (owner, 2026-12-26) ---------------------------------------------------
// With two or more players open, a pill beside the controls names the one shown; a tap shows the next.
function nextPlayer(players, current) {
    var list = players || [];
    if (list.length < 2) return current || null;
    var i = list.indexOf(current);
    return list[(i + 1) % list.length];
}
// The pill's name: the player's app name, short ("Spotify", "Firefox"), else "Player".
function playerName(identity) {
    var s = String(identity || "").trim();
    if (!s) return "Player";
    s = s.replace(/^Mozilla\s+/i, "").replace(/\s+(Web Browser|Media Player)$/i, "");
    return s.length > 14 ? s.slice(0, 13) + "\u2026" : s;
}
