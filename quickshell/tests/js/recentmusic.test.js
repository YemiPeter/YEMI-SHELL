// Songs played lately (services/recentmusic.js), for the music card's idle face.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../services/recentmusic.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.R={MAX,spotifyUri,entry,key,add,playCommand,subline};", C);
const R = C.R;
const J = v => JSON.parse(JSON.stringify(v));

test("Spotify links from the player's metadata", () => {
    assert.strictEqual(R.spotifyUri("https://open.spotify.com/track/abc123", ""), "spotify:track:abc123");
    assert.strictEqual(R.spotifyUri("", "/com/spotify/track/xyz9"), "spotify:track:xyz9");
    assert.strictEqual(R.spotifyUri("spotify:track:Q1", ""), "spotify:track:Q1");
    assert.strictEqual(R.spotifyUri("https://youtube.com/watch?v=1", "/org/mpris/1"), "");
});

test("an entry: needs a title, keeps web links and only real artwork", () => {
    assert.strictEqual(R.entry("  ", "x", "", "", "", "", 1), null);
    const e = R.entry("Remind Me", "Eminem", "https://i.scdn.co/a", "Spotify", "https://open.spotify.com/track/t1", "", 5);
    assert.deepStrictEqual(J(e), { title: "Remind Me", artist: "Eminem", art: "https://i.scdn.co/a", player: "Spotify", uri: "spotify:track:t1", t: 5 });
    const y = R.entry("Song", "", "image://x", "Firefox", "https://music.youtube.com/watch?v=1", "", 5);
    assert.strictEqual(y.uri, "https://music.youtube.com/watch?v=1");
    assert.strictEqual(y.art, "");
});

test("the list: newest first, each song once, at most four", () => {
    let l = [];
    for (const t of ["a", "b", "c", "d", "e"]) l = R.add(l, R.entry(t, "x", "", "", "", "", 1));
    assert.deepStrictEqual(J(l.map(e => e.title)), ["e", "d", "c", "b"]);
    l = R.add(l, R.entry("C", "X", "", "", "", "", 2));   // same song, any case: moves to the front
    assert.deepStrictEqual(J(l.map(e => e.title)), ["C", "e", "d", "b"]);
    assert.strictEqual(R.add(l, null).length, 4);
});

test("playing a song again", () => {
    const s = { uri: "spotify:track:t1" };
    assert.deepStrictEqual(J(R.playCommand(s, true)), ["playerctl", "--player=spotify", "open", "spotify:track:t1"]);
    assert.deepStrictEqual(J(R.playCommand(s, false)), ["xdg-open", "spotify:track:t1"]);
    assert.deepStrictEqual(J(R.playCommand({ uri: "https://y.t/1" }, true)), ["xdg-open", "https://y.t/1"]);
    assert.deepStrictEqual(J(R.playCommand({ uri: "" }, true)), []);
    assert.strictEqual(R.subline({ artist: "Eminem", player: "Spotify" }), "Eminem · Spotify");
    assert.strictEqual(R.subline({ artist: "", player: "Firefox" }), "Firefox");
});
