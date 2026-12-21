// The Mac style's menu bar tray (qi/yemi/TrayFilter.js): Wi-Fi and Bluetooth applets are left out
// because the menu bar has its own menus for them; everything else stays.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/TrayFilter.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.hidden=hidden;", C);

test("nm-applet and blueman are left out (the menu bar has Wi-Fi and Bluetooth)", () => {
    assert.ok(C.hidden({ id: "nm-applet", title: "Network", iconName: "nm-signal-100" }));
    assert.ok(C.hidden({ id: "blueman", title: "blueman", iconName: "blueman-tray" }));
});

test("KDE Connect stays out, as upstream", () => {
    assert.ok(C.hidden({ id: "kdeconnectd", title: "KDE Connect", iconName: "kdeconnect" }));
});

test("other apps stay, even with network or bluetooth words in their title", () => {
    for (const item of [
        { id: "Claude_status_icon_1", title: "", iconName: "" },
        { id: "spotify-client", title: "Spotify", iconName: "spotify" },
        { id: "steam", title: "Steam", iconName: "steam" },
        { id: "vpn-tool", title: "Network VPN", iconName: "network-vpn" },
        { id: "blueman-like", title: "Bluetooth helper", iconName: "bluetooth" },
    ]) assert.ok(!C.hidden(item), item.id);
});
