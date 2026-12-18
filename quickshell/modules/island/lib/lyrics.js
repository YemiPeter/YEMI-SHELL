// Picking lyrics from lrclib.net. Its exact lookup (/api/get) wants the
// length within about 2 s, and Spotify's length often differs (a song
// Spotify calls 3:03 is 3:11 there), so the shell falls back to
// /api/search and takes the synced result closest in length.
var maxGap = 20;   // seconds; a bigger gap is likely another version

function pickSynced(results, duration) {
    if (!results || !results.length) return "";
    var best = "", bestGap = Infinity;
    for (var i = 0; i < results.length; i++) {
        var r = results[i];
        if (!r || !r.syncedLyrics) continue;
        if (!(duration > 0)) return r.syncedLyrics;
        var gap = Math.abs((r.duration || 0) - duration);
        if (gap <= maxGap && gap < bestGap) { best = r.syncedLyrics; bestGap = gap; }
    }
    return best;
}
