pragma ComponentBehavior: Bound

import QtQuick
import qs.compositor
import "Singletons"

/**
 * BAR sub-surface: per-element visibility toggles for the floating bar strip —
 * the left (workspaces) pill, the right (status) pills, both at once, and the
 * dock-style running-app strip. The floating drop shadow row is Niri-only
 * (QML shadows render as a frosted halo under Hyprland's layer blur) so it
 * is hidden on Hyprland. Reached from Appearance via the "Bar" nav row and
 * morphs back to it on the back chevron or an empty click.
 */
SettingsSurface {
    id: root

    backSurface: "appearance"
    implicitHeight: content.implicitHeight
    // Pill-bar rows apply only to the pill style; the island has no wings.
    readonly property bool pillStyle: Flags.barStyle !== "island"
    rows: [
        { item: styleRow, kind: "seg", vals: ["pill", "island"], get: function () { return Flags.barStyle === "island" ? "island" : "pill"; }, set: function (v) { Flags.barStyle = v; } },
        ...(root.pillStyle ? [
            { item: leftRow, kind: "toggle", get: function () { return Flags.barLeftVisible; }, set: function (v) { Flags.barLeftVisible = v; } },
            { item: rightRow, kind: "toggle", get: function () { return Flags.barRightVisible; }, set: function (v) { Flags.barRightVisible = v; } },
            { item: sidesRow, kind: "toggle", get: function () { return Flags.barLeftVisible || Flags.barRightVisible; }, set: function (v) { Flags.barLeftVisible = v; Flags.barRightVisible = v; } },
            { item: appsRow, kind: "toggle", get: function () { return Flags.barAppIcons; }, set: function (v) { Flags.barAppIcons = v; } },
            { item: tintRow, kind: "toggle", get: function () { return Flags.barAppIconTint; }, set: function (v) { Flags.barAppIconTint = v; } },
            // Floating shadow is a Niri-only feature (Compositor.qmlShadows):
            // keep it out of keyboard nav on Hyprland where the row is hidden.
            ...(Compositor.isNiri ? [{ item: shadowRow, kind: "toggle", get: function () { return Flags.barShadow; }, set: function (v) { Flags.barShadow = v; } }] : [])
        ] : [])
    ]

    // White-filled copies of the fluent icons (the pack ships them baked
    // black, which is invisible on the dark surface) generated into
    // assets/icons/fluent-white/.
    readonly property string icRoot: Qt.resolvedUrl("../../assets/icons/fluent-white/").toString()

    Column {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        SettingsHeader {
            s: root.s
            title: "BAR"
            showBack: true
        }

        Item { width: 1; height: 12 * root.s }

        SettingsRow {
            id: styleRow
            surface: root
            sourceIcon: root.icRoot + "desktop.svg"
            sourceIconColor: "#FFFFFF"
            name: "Bar style"
            sub: root.pillStyle ? "Pill bar with side pills" : "Floating dynamic island"

            SettingsSeg {
                s: root.s
                options: [{ label: "Pill", value: "pill" }, { label: "Island", value: "island" }]
                value: Flags.barStyle === "island" ? "island" : "pill"
                onPicked: (v) => Flags.barStyle = v
            }
        }

        SettingsRow {
            id: leftRow
            visible: root.pillStyle
            surface: root
            sourceIcon: root.icRoot + "panel-left-expand.svg"
            sourceIconColor: "#FFFFFF"
            name: "Left pill"
            sub: "Workspaces pill"

            LinkToggle {
                s: root.s
                on: Flags.barLeftVisible
                onToggled: Flags.barLeftVisible = !Flags.barLeftVisible
            }
        }

        SettingsRow {
            id: rightRow
            visible: root.pillStyle
            surface: root
            sourceIcon: root.icRoot + "settings-cog-multiple.svg"
            sourceIconColor: "#FFFFFF"
            name: "Right pill"
            sub: "Status pills (volume, network, battery)"

            LinkToggle {
                s: root.s
                on: Flags.barRightVisible
                onToggled: Flags.barRightVisible = !Flags.barRightVisible
            }
        }

        // Master toggle: hides/shows BOTH side pills at once. On when either
        // side is visible; toggling flips both together.
        SettingsRow {
            id: sidesRow
            visible: root.pillStyle
            surface: root
            sourceIcon: root.icRoot + "desktop.svg"
            sourceIconColor: "#FFFFFF"
            name: "Sides"
            sub: "Hide/show both side pills at once"

            LinkToggle {
                s: root.s
                on: Flags.barLeftVisible || Flags.barRightVisible
                onToggled: {
                    var show = !(Flags.barLeftVisible || Flags.barRightVisible);
                    Flags.barLeftVisible = show;
                    Flags.barRightVisible = show;
                }
            }
        }

        SettingsRow {
            id: appsRow
            visible: root.pillStyle
            surface: root
            sourceIcon: root.icRoot + "apps.svg"
            sourceIconColor: "#FFFFFF"
            name: "App icons"
            sub: "Dock-style running-app strip"

            LinkToggle {
                s: root.s
                on: Flags.barAppIcons
                onToggled: Flags.barAppIcons = !Flags.barAppIcons
            }
        }

         SettingsRow {
            id: tintRow
            visible: root.pillStyle
            surface: root
            // Last row on Hyprland where the Niri-only shadow row is hidden.
            last: !Compositor.isNiri
            sourceIcon: root.icRoot + "paint-bucket.svg"
            sourceIconColor: "#FFFFFF"
            name: "Icon tint"
            sub: "Recolor app icons with the wallpaper theme"

            LinkToggle {
                s: root.s
                on: Flags.barAppIconTint
                onToggled: Flags.barAppIconTint = !Flags.barAppIconTint
            }
        }

        SettingsRow {
            id: shadowRow
            surface: root
            last: true
            // Niri-only: QML shadows read as a frosted halo under Hyprland's
            // layer blur (see Compositor.qmlShadows), so hide the toggle there.
            visible: Compositor.isNiri && root.pillStyle
            sourceIcon: root.icRoot + "dark-theme.svg"
            sourceIconColor: "#FFFFFF"
            name: "Floating shadow"
            sub: "Drop shadows behind pills & icons"

            LinkToggle {
                s: root.s
                on: Flags.barShadow
                onToggled: Flags.barShadow = !Flags.barShadow
            }
        }
    }
}