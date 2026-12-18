// The media card's bottom row (docs/ISLAND.md 9.3): the lyric line at rest
// when the song has synced lyrics, the volume bar while the pointer is over
// the card or when there are no lyrics.
function bottomRow(hovered, hasLyrics) {
    return !hovered && hasLyrics ? "lyric" : "volume";
}

// The line to show: the one being sung, or a note in an intro or an
// instrumental stretch (so the row does not flick back to the volume bar).
function lyricText(lines, index) {
    if (!lines || lines.length === 0) return "";
    var t = index >= 0 && index < lines.length ? String(lines[index].text || "").trim() : "";
    return t !== "" ? t : "\u266A";
}
