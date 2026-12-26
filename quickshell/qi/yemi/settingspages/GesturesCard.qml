// YEMI-Shell: Settings → Dynamic Island, "Gestures" (owner's design, 2026-12-26; page design A). One switch for the touchpad
// swipe between the open island's pages (rosa's navigationGestures; IslandDashboard.navigationSwipe). Kept for people who
// like it; the owner keeps it off. Reads and writes through `nav` (RosaPage hands in ShelfNavigation; tests a stand-in
// with `gestures` and set()). It replaces rosa's "Navigation & Favorites" card (its bar never shows on the owner's island).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look

Look.Section {
    id: card
    objectName: "yemiGestures"
    property var nav: null
    title: "Gestures"
    Look.SwitchTile {
        objectName: "swipePages"
        label: "Swipe between pages"
        hint: "With the island open, slide two fingers left or right on the touchpad to flip between Home, File tray and Extensions"
        checked: card.nav ? card.nav.gestures === true : false
        onToggled: on => { if (card.nav) card.nav.set("navigationGestures", on) }
    }
}
