// The island's Camera mirror (qi/yemi/notchcamera/notchcamera.js; owner, 2026-12-25, layout A).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchcamera/notchcamera.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.K={WIDTH,HEIGHT,MARGIN,PICTURE_H,size,snapshotPath,fileName,problemText};", C);
const K = C.K;
const J = v => JSON.parse(JSON.stringify(v));

test("size on the island", () => {
    assert.deepStrictEqual(J(K.size(1)), { width: 520, height: 300 });
    assert.deepStrictEqual(J(K.size(0)), { width: 520, height: 300 });
    assert.ok(K.PICTURE_H < K.HEIGHT - K.MARGIN - 50, "room for the keys under the picture");
});

test("snapshot file names", () => {
    const d = new Date(2026, 11, 5, 7, 4, 9);
    assert.strictEqual(K.snapshotPath("/home/y", d), "/home/y/Pictures/Camera mirror 2026-12-05 07-04-09.jpg");
    assert.strictEqual(K.snapshotPath("/home/y/", d), "/home/y/Pictures/Camera mirror 2026-12-05 07-04-09.jpg");
    assert.strictEqual(K.fileName("/home/y/Pictures/a b.jpg"), "a b.jpg");
});

test("what the card says without a picture", () => {
    assert.strictEqual(K.problemText(0, ""), "No camera connected");
    assert.strictEqual(K.problemText(1, "Camera is busy"), "Camera is busy");
    assert.strictEqual(K.problemText(2, ""), "");
});
