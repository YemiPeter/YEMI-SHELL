// Tests for modules/pill/lib/trayfilter.js (tray items the pill hides).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load } = require("./load");
const T = load("trayfilter.js");

test("isHidden drops the Wi-Fi and Bluetooth applets, case-insensitively", () => {
    assert.equal(T.isHidden({ id: "nm-applet" }), true);
    assert.equal(T.isHidden({ id: "blueman" }), true);
    assert.equal(T.isHidden({ id: "Blueman" }), true);
});

test("isHidden keeps every other tray item", () => {
    assert.equal(T.isHidden({ id: "Cachy-Update" }), false);
    assert.equal(T.isHidden({ id: "Claude_status_icon_1" }), false);
    assert.equal(T.isHidden({ id: "nm-applet-extra" }), false);
    assert.equal(T.isHidden({}), false);
    assert.equal(T.isHidden(null), false);
});

test("visibleCount counts only the items left after hiding", () => {
    assert.equal(T.visibleCount([{ id: "nm-applet" }, { id: "blueman" }]), 0);
    assert.equal(T.visibleCount([{ id: "nm-applet" }, { id: "Cachy-Update" }]), 1);
    assert.equal(T.visibleCount([]), 0);
    assert.equal(T.visibleCount(null), 0);
});
