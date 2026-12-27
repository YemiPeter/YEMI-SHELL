// The Mac style's hide-on-fullscreen check reads hyprctl's answer (qi/yemi/fullscreenfocus.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/fullscreenfocus.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.F={parse,focused};", C);
const J = v => JSON.parse(JSON.stringify(v));
const mons = [{ id: 0, name: "eDP-1", activeWorkspace: { id: 3 }, specialWorkspace: { id: 0 } },
              { id: 1, name: "DP-2", activeWorkspace: { id: 5 }, specialWorkspace: { id: -98 } }];
const win = o => Object.assign({ address: "0x1", title: "x", fullscreen: 2, monitor: 0, workspace: { id: 3 } }, o);
const answer = w => JSON.stringify(w, null, 4) + "\n\n\n" + JSON.stringify(mons, null, 4) + "\n";

test("a fullscreen window names its screen", () => {
    assert.deepStrictEqual(J(C.F.focused(answer(win()))), { "eDP-1": true });
    assert.deepStrictEqual(J(C.F.focused(answer(win({ monitor: 1, workspace: { id: -98 } })))), { "DP-2": true });
});
test("maximised, on another workspace, or nothing focused: no screen", () => {
    for (const w of [win({ fullscreen: 1 }), win({ workspace: { id: 4 } }), win({ address: "0x0" }), {}])
        assert.deepStrictEqual(J(C.F.focused(answer(w))), {});
});
test("a window title with brackets does not break it", () => {
    assert.deepStrictEqual(J(C.F.focused(answer(win({ title: "if (a) {} [b]" })))), { "eDP-1": true });
});
test("no real answer means not known, never an error", () => {
    for (const t of ["", undefined, "Couldn't connect to /run/user/1/hypr/x/.socket.sock. (4)",
                     "HYPRLAND_INSTANCE_SIGNATURE not set! (is hyprland running?)", JSON.stringify(win()), "{}\n\n\nunknown request"])
        assert.strictEqual(C.F.focused(t), null);
});
