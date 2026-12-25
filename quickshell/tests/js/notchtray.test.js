// The island's File tray (qi/yemi/notchtray/notchtray.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchtray/notchtray.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.Y={LOOKS,normLook,size,kind,tint,glyph,glyphInk,sizeText,sizeLine,detail,folderOf,bigLine,summary,totalSize,chosen,choose};", C);
const Y = C.Y;
const J = v => JSON.parse(JSON.stringify(v));

test("three looks, B (big) by default", () => {
    assert.deepStrictEqual(J(Y.LOOKS), ["big", "shelf", "list"]);
    assert.strictEqual(Y.normLook(undefined), "big");
    assert.strictEqual(Y.normLook("nope"), "big");
    assert.strictEqual(Y.normLook("list"), "list");
    assert.deepStrictEqual(J(Y.size(1)), { width: 800, height: 300 });
});

test("what a file is", () => {
    assert.strictEqual(Y.kind({ name: "a.JPG" }), "photo");
    assert.strictEqual(Y.kind({ name: "x", mime: "image/png" }), "photo");
    assert.strictEqual(Y.kind({ name: "clip.mp4" }), "video");
    assert.strictEqual(Y.kind({ name: "song.flac" }), "audio");
    assert.strictEqual(Y.kind({ name: "Invoice.pdf" }), "pdf");
    assert.strictEqual(Y.kind({ name: "w.tar.gz" }), "zip");
    assert.strictEqual(Y.kind({ name: "notes.md" }), "text");
    assert.strictEqual(Y.kind({ name: "island", directory: true }), "folder");
    assert.strictEqual(Y.kind({ name: "blob.bin" }), "other");
    assert.strictEqual(Y.kind(null), "other");
    for (const k of ["photo", "video", "audio", "pdf", "zip", "text", "folder", "other", "nope"]) {
        assert.strictEqual(Y.tint(k).length, 2, k);
        assert.ok(Y.glyph(k), k);
    }
    assert.strictEqual(Y.glyphInk("text"), "#343a40");
    assert.strictEqual(Y.glyphInk("pdf"), "#ffffff");
});

test("sizes and lines", () => {
    assert.strictEqual(Y.sizeText(512), "512 bytes");
    assert.strictEqual(Y.sizeText(318 * 1024), "318 KB");
    assert.strictEqual(Y.sizeText(4.2 * 1048576), "4.2 MB");
    assert.strictEqual(Y.sizeText(3 * 1073741824), "3.0 GB");
    assert.strictEqual(Y.sizeLine({ directory: true, count: 12 }), "12 items");
    assert.strictEqual(Y.sizeLine({ directory: true, count: 1 }), "1 item");
    assert.strictEqual(Y.sizeLine({ size: 2048 }), "2 KB");
    assert.strictEqual(Y.folderOf("/home/y/Downloads/a.png"), "Downloads");
    assert.strictEqual(Y.folderOf("a.png"), "");
    assert.strictEqual(Y.bigLine({ size: 4404019, dimensions: "4032 × 3024", path: "/home/y/Downloads/b.jpg" }), "4.2 MB  ·  4032 × 3024  ·  from Downloads");
    assert.strictEqual(Y.bigLine({ size: 1024, path: "/b.txt" }), "1 KB");
    assert.strictEqual(Y.bigLine(null), "");
});

test("the tray's count and total", () => {
    const items = [{ size: 100, pinned: true }, { size: 50 }, { directory: true, size: 4096, count: 3 }];
    assert.strictEqual(Y.summary(items), "3 files  ·  1 pinned");
    assert.strictEqual(Y.summary([{ size: 1 }]), "1 file");
    assert.strictEqual(Y.summary([]), "0 files");
    assert.strictEqual(Y.totalSize(items), 150);
});

test("choosing files", () => {
    const items = [{ path: "/a" }, { path: "/b" }, { path: "/c" }];
    assert.strictEqual(Y.chosen(items, []).path, "/a");               // nothing picked: the newest
    assert.strictEqual(Y.chosen(items, ["/gone", "/c"]).path, "/c");
    assert.strictEqual(Y.chosen([], ["/a"]), null);
    assert.deepStrictEqual(J(Y.choose(["/a"], "/b", false)), ["/b"]);
    assert.deepStrictEqual(J(Y.choose(["/a"], "/b", true)), ["/a", "/b"]);
    assert.deepStrictEqual(J(Y.choose(["/a", "/b"], "/a", true)), ["/b"]);
});
