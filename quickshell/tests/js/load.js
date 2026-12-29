// Loads a QML-style JS library (plain top-level functions) into a fresh VM
// context and returns it, so its functions can be called from node:test.
const vm = require("node:vm");
const fs = require("node:fs");
const path = require("node:path");

const LIB = path.resolve(__dirname, "..", "..", "modules", "pill", "lib");
const ALT = path.resolve(__dirname, "..", "..", "modules", "altswitcher");
const ISLAND = path.resolve(__dirname, "..", "..", "modules", "island", "lib");
const LAUNCHER = path.resolve(__dirname, "..", "..", "modules", "island", "launcher", "lib");
const DOCK = path.resolve(__dirname, "..", "..", "modules", "island", "dock", "lib");
const REPO = path.resolve(__dirname, "..", "..", "..");

function load(name, dir) {
    const ctx = {}, file = path.join(dir || LIB, name);
    vm.createContext(ctx);
    // .pragma and .import are not JavaScript, only QML knows them; an imported file is loaded the same way
    const src = fs.readFileSync(file, "utf8").replace(/^\.pragma library/m, "//")
        .replace(/^\.import "([^"]+)" as (\w+)/gm, (all, rel, as) => { ctx[as] = load(rel, path.dirname(file)); return "//"; });
    vm.runInContext(src, ctx, { filename: name });
    return ctx;
}

// Real config files from the repo, used as fixtures.
function repoFile(rel) {
    return fs.readFileSync(path.join(REPO, rel), "utf8");
}

module.exports = { load, repoFile, ALT, ISLAND, LAUNCHER, DOCK };
