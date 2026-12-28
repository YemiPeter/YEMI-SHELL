// YEMI-Shell: Settings → Dynamic Island, "Contextual icons" (owner's design, 2026-12-26; page design A). One switch in place of
// rosa's long Contextual Icons card: the small icons at the ends of the closed island pick themselves from what is going
// on (a download, a device, a timer...) or stay plain. It is rosa's iconPolicySmart (ActivityIconPolicy); the sizes, state
// icons and per-event overrides keep their values. Reads and writes through `policy` (RosaPage hands in
// ActivityIconPolicy; tests a stand-in with the same preferences, spec.defaults and set()).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look

Look.Section {
    id: card
    objectName: "yemiContextIcons"
    property var policy: null
    title: "Contextual icons"
    Look.SwitchTile {
        objectName: "contextIcons"
        label: "Contextual icons"
        hint: "The small icons at the ends of the island show what is going on: a download, a device, a timer"
        checked: {
            if (!card.policy) return true;
            const saved = card.policy.preferences ? card.policy.preferences.iconPolicySmart : undefined;
            return saved === undefined ? card.policy.spec.defaults.iconPolicySmart !== false : saved === true;
        }
        onToggled: on => { if (card.policy) card.policy.set("iconPolicySmart", on) }
    }
}
