// The island's Storage page (qi/yemi/notchstorage/notchstorage.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchstorage/notchstorage.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.D={DOTS,size,bytes,share,percent,litDots,level,freeLine,FOLDERS,folderPaths,parseDu,folderRows};", C);
const D = C.D;
const J = v => JSON.parse(JSON.stringify(v));

test("size and bytes", () => {
    assert.deepStrictEqual(J(D.size(1)), { width: 800, height: 300 });
    assert.strictEqual(D.bytes(312e9), "312 GB");
    assert.strictEqual(D.bytes(4.24e9), "4.2 GB");
    assert.strictEqual(D.bytes(12.4e9), "12 GB");      // past 10 GB: no decimal
    assert.strictEqual(D.bytes(820e6), "820 MB");
    assert.strictEqual(D.bytes(12e3), "12 KB");
    assert.strictEqual(D.bytes(5), "5 B");
    assert.strictEqual(D.bytes(1.5e12), "1.5 TB");
    assert.strictEqual(D.bytes(-1), "0 B");
});

test("the disk: dots, level and free line", () => {
    assert.strictEqual(D.DOTS, 384);
    assert.strictEqual(D.litDots(250, 500), 192);
    assert.strictEqual(D.litDots(1, 0), 0);
    assert.strictEqual(D.percent(312, 500), 62);
    assert.strictEqual(D.level(50, 100), "good");
    assert.strictEqual(D.level(86, 100), "warn");
    assert.strictEqual(D.level(96, 100), "bad");
    assert.strictEqual(D.freeLine(188e9, 500e9), "188 GB free of 500 GB");
});

test("folders: measured with du, biggest first", () => {
    const paths = D.folderPaths("/home/y/");
    assert.strictEqual(paths[0], "/home/y/Downloads");
    assert.ok(paths.includes("/home/y/.local/share/Trash"));
    const sizes = D.parseDu("1000\t/home/y/Downloads\n5000\t/home/y/Pictures\nnoise\n250\t/home/y/.cache\n");
    assert.deepStrictEqual(J(sizes), { "/home/y/Downloads": 1000, "/home/y/Pictures": 5000, "/home/y/.cache": 250 });
    const rows = D.folderRows(sizes, "/home/y");
    assert.deepStrictEqual(J(rows.map(r => r.name)), ["Pictures", "Downloads", "Cache"]);   // missing folders left out
    assert.strictEqual(rows[0].part, 1);
    assert.strictEqual(rows[1].part, 0.2);
    assert.deepStrictEqual(J(D.folderRows({}, "/home/y")), []);
});
