// YEMI-Shell: the pages behind the rows of Settings → Bar & Island (barisland.js has their names and where they belong; the
// window gives the page's id). Short lists of choices are here, the bigger pages in files of their own.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.qi.services
import qs.qi.components
import qs.qi.ui.settings.widgets
import qs.qi.rosa.services as Rosa
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barpanel/barpanel.js" as Panel
import "barisland.js" as B
import "chooseisland.js" as K

ContentPage {
    id: root
    signal navigate(string page)
    property string pageId: ""
    readonly property var lk: QsSingletons.Look
    readonly property var flags: QsSingletons.Flags
    readonly property var config: Rosa.IslandConfig
    readonly property var topbar: ShellConfig.options.topbar
    readonly property int screens: Quickshell.screens.length
    readonly property var pages: ({
        "bar-controls": controls, "bar-colours": colours, "bar-where": where, "bar-datetime": design, "bar-font": font,
        "island-shape": shape, "island-resting": resting, "island-face": face, "island-material": material, "island-size": size,
        "island-designs": designs, "island-cards": cards, "island-animations": animations,
        "island-popups": popups, "island-calls": calls, "island-position": position, "desktop-style": style
    })
    onPageIdChanged: contentItem.contentY = 0
    Loader { objectName: "subPage"; Layout.fillWidth: true; sourceComponent: root.pages[root.pageId] || null }

    // ── the bar ──
    Component { id: controls
        Look.Section {
            Repeater {
                model: Panel.BUTTONS
                Look.SettingRow {
                    required property var modelData
                    objectName: "button-" + modelData.key
                    label: modelData.name
                    checked: !Panel.has(root.flags.barControlsOff, modelData.key)
                    onToggled: on => root.flags.barControlsOff = Panel.switched(root.flags.barControlsOff, modelData.key, on)
                }
            }
        }
    }
    Component { id: colours
        PickList {
            options: B.COLOURS; current: root.topbar.foregroundMode
            onPicked: key => root.topbar.foregroundMode = key
            has: (option, on) => option.key === "custom" && on
            extra: Component { ColorSetting {
                objectName: "ownColour"; compact: true; label: "Your own colour"
                value: root.topbar.foregroundColor; onPicked: colour => root.topbar.foregroundColor = String(colour)
            } }
        }
    }

    // ── the date and time ──
    Component { id: where
        PickList {
            options: B.PLACES; current: root.flags.islandShowsTime ? "island" : "bar"
            // on the island: the clock with the day under it, so the date comes along (another one: Island designs)
            onPicked: key => { if (key === "island") root.flags.islandRestClock = "day"; root.flags.islandTime = key === "island" }
        }
    }
    Component { id: design; BarDesignCard {} }
    Component { id: font; BarFontCard {} }

    // ── the island ──
    Component { id: shape; ShapeCard { config: root.config; screens: root.screens } }
    Component { id: resting
        PickList {
            options: K.RESTING; current: K.resting(root.config.s("interactionPreset"))
            onPicked: key => root.config.setStyle("interactionPreset", K.presetFor(key, root.config.s("interactionPreset")))
        }
    }
    Component { id: face; FaceScripts {} }
    Component { id: material
        ColumnLayout {
            spacing: 18
            component Sample: Rectangle {
                property color above: "black"
                property color below: above
                width: 44; height: 30; radius: 10; border.width: 1; border.color: "#33ffffff"
                gradient: Gradient { GradientStop { position: 0; color: above } GradientStop { position: 1; color: below } }
            }
            PickList {
                title: root.flags.barStyle === "quickintosh" ? "The bar and the island" : "The island"
                options: B.MATERIALS; current: B.pick(B.MATERIALS, root.flags.islandMaterial).key
                onPicked: key => root.flags.islandMaterial = key
                extra: Component { Sample { above: option.key === "solid" ? "#1c1d21" : Qt.tint("#1c1d21", Qt.alpha(root.lk.accent, 0.22)) } }
            }
            PickList {
                title: "The island when it is open"
                options: K.MATERIALS; current: K.material(root.config.s("shelfMaterial"))
                onPicked: key => root.config.setStyle("shelfMaterial", key)
                extra: Component { Sample {
                    above: option.key === "glass" ? "#7fb6d4ff" : option.key === "black" ? "black" : Qt.darker(root.lk.accent, 2.6)
                    below: option.key === "glass" ? "#30ffffff" : "black"
                } }
            }
        }
    }
    Component { id: size
        Look.Section {
            Look.Slider { objectName: "openWidth"; label: "Open width"; unit: "px"; from: K.WIDTH.from; to: K.WIDTH.to; step: K.WIDTH.step
                value: root.config.s("shelfWidth") || K.WIDTH.from; onMoved: v => root.config.setStyle("shelfWidth", v) }
            Look.Slider { objectName: "openHeight"; label: "Open height"; unit: "px"; from: K.HEIGHT.from; to: K.HEIGHT.to; step: K.HEIGHT.step
                value: root.config.s("shelfHeight") || K.HEIGHT.from; onMoved: v => root.config.setStyle("shelfHeight", v) }
        }
    }
    Component { id: designs; IslandDesignsCard { config: root.config } }
    Component { id: cards; IslandCards {} }
    Component { id: animations; AnimationsCard { config: root.config } }

    // ── pop-ups, calls, the rest ──
    Component { id: popups; PopupsCard { config: root.config; prefs: Rosa.Prefs } }
    Component { id: calls; CallsCard { config: root.config } }
    Component { id: position; PositionCard { config: root.config; screens: root.screens } }
    Component { id: style
        PickList {
            options: B.STYLES; current: B.pick(B.STYLES, root.flags.barStyle).key
            onPicked: key => root.flags.barStyle = key
        }
    }
}
