// YEMI-Shell: Settings → Bar & Island, the five tabs (owner's drawing, 2026-12-28; docs/BAR.md): cards of tidy rows, two side
// by side when there is room. barisland.js says which rows there are; `does` here says what each one sets or shows. The
// settings themselves are handed in (BarIslandPage.qml has the real ones, tests give stand-ins).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock/barclock.js" as C
import "barisland.js" as B
import "chooseisland.js" as K
import "islanddesigns.js" as D
import "islandpage.js" as P

ColumnLayout {
    id: page
    property var config: null                 // the island's settings: s(name), setStyle(name, value), reset()
    property var prefs: null                  // its sounds: sfxEnabled, set(name, value)
    property var topbar: null                 // the bar's: notchVisible, clockVisible, clockTextVisible, foregroundMode
    property var menuBar: null                // hideMode, autoHide
    property var nav: null                    // the open island's swipe: gestures, set(name, value)
    property var policy: null                 // the contextual icons: preferences, spec.defaults, set(name, value)
    property int screens: 1
    signal open(string page)

    readonly property var lk: QsSingletons.Look
    readonly property var flags: QsSingletons.Flags
    readonly property bool onIsland: flags.islandShowsTime
    readonly property var have: [onIsland ? "islandTime" : "barTime"].concat(!onIsland && C.design(flags.barClock) === "plain" ? ["fonts"] : [], K.showOtherScreens(screens) ? ["screens"] : [])
    readonly property var all: B.tabs(flags.barStyle, have)
    property string wish: ""                  // a tab, a row's name (from the search) or an old page's name: the tab it stands for shows
    readonly property string tab: B.tabOf(wish, flags.barStyle, have) || B.start(all)
    readonly property var now: all.filter(t => t.id === tab)[0] || null
    function choose(id) { wish = id }
    function reveal(what) { if (what !== B.PAGE) wish = what }
    Component.onDestruction: B.remember(tab)

    function get(name) { return config ? config.s(name) : undefined }
    function flag(name) { return { on: () => flags[name] === true, set: on => flags[name] = on } }
    function own(name) { return { on: () => get(name) === true, set: on => config.setStyle(name, on) } }
    function bar(name) { return { on: () => topbar[name] === true, set: on => topbar[name] = on } }
    readonly property var does: ({
        controls: flag("barControls"), background: flag("barBackground"), animated: flag("barControlsAnimated"),
        hide: { on: () => B.hides(menuBar), set: on => { const w = B.hideWrites(on); menuBar.hideMode = w.hideMode; menuBar.autoHide = w.autoHide } },
        colours: { says: () => B.pick(B.COLOURS, topbar.foregroundMode).short },
        date: bar("clockTextVisible"), clock: bar("clockVisible"),
        where: { says: () => onIsland ? "Island" : "Bar" },
        design: { says: () => C.label(flags.barClock) },
        clockDesign: { says: () => D.label(D.ROWS[0], D.current(D.ROWS[0], flags.islandRestClock)) },
        font: { says: () => C.font(flags.barClockFont).label },
        // off also stops the island from starting; on makes sure that it can be opened (an old switch without a button)
        show: { on: () => topbar.notchVisible === true && get("enabled") === true,
                set: on => { topbar.notchVisible = on; config.setStyle("enabled", on); if (on) config.setStyle("dashboardEnabled", true) } },
        shape: { says: () => B.pick(K.SHAPES, get("surfaceMode")).label },
        screens: { says: () => B.pick(K.SHAPES, get("externalSurfaceMode")).label },
        resting: { says: () => B.pick(K.RESTING, K.resting(get("interactionPreset"))).label },
        material: { says: () => B.pick(B.MATERIALS, flags.islandMaterial).label },
        materialAlone: { says: () => B.pick(B.MATERIALS, flags.islandMaterial).label },
        hover: own("shelfOpenOnHover"),
        animations: { says: () => { const m = P.motion(get); return m ? B.pick(P.MOTIONS, m).label : "Your own mix" } },
        workspace: { on: () => get("srcDesk") !== false, set: on => config.setStyle("srcDesk", on) },
        icons: { on: () => { const saved = policy.preferences ? policy.preferences.iconPolicySmart : undefined; return saved === undefined ? policy.spec.defaults.iconPolicySmart !== false : saved === true },
                 set: on => policy.set("iconPolicySmart", on) },
        battery: flag("islandRestBattery"), smart: flag("islandRestSmartBattery"), red: flag("islandRestTimerUrgent"),
        swipe: { on: () => nav.gestures === true, set: on => nav.set("navigationGestures", on) },
        sounds: { on: () => prefs.sfxEnabled === true, set: on => { prefs.set("sfxEnabled", on); if (on) config.setStyle("sfx", true) } },
        style: { says: () => B.pick(B.STYLES, flags.barStyle).label },
        styleOfPill: { says: () => B.pick(B.STYLES, flags.barStyle).label }
    })
    spacing: 22

    // ── the tabs ──
    Item {
        id: strip
        objectName: "tabs"
        visible: page.all.length > 1
        Layout.fillWidth: true; implicitHeight: 47
        Accessible.role: Accessible.PageTabList
        readonly property real words: { let w = 0; for (let i = 0; i < names.count; i++) w += names.itemAt(i)?.width || 0; return w }
        Rectangle { y: 46; width: parent.width; height: 1; color: page.lk.rim }
        Row {
            id: row
            spacing: Math.max(10, Math.min(26, (strip.width - strip.words) / Math.max(1, names.count - 1)))
            Repeater {
                id: names
                model: page.all
                Item {
                    id: name
                    required property var modelData
                    required property int index
                    readonly property bool on: page.tab === modelData.id
                    function step(by) { const to = page.all[index + by]; if (!to) return; page.choose(to.id); names.itemAt(index + by).forceActiveFocus() }
                    objectName: "tab-" + modelData.id
                    width: word.implicitWidth + 4; height: 46
                    activeFocusOnTab: true
                    Accessible.role: Accessible.PageTab; Accessible.name: modelData.name; Accessible.selected: on
                    Accessible.onPressAction: page.choose(modelData.id)
                    Rectangle { anchors { fill: parent; topMargin: 6; bottomMargin: 6; leftMargin: -5; rightMargin: -5 } radius: 10; color: "transparent"; visible: name.activeFocus; border.width: 2; border.color: page.lk.accent }
                    Text { id: word; anchors.centerIn: parent; text: name.modelData.name; color: name.on || hov.hovered ? page.lk.text : page.lk.textDim
                           font.family: page.lk.font; font.pixelSize: strip.width < 440 ? 14 : 15; font.weight: Font.DemiBold }
                    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: page.choose(name.modelData.id) }
                    Keys.onSpacePressed: page.choose(modelData.id)
                    Keys.onReturnPressed: page.choose(modelData.id)
                    Keys.onLeftPressed: step(-1)
                    Keys.onRightPressed: step(1)
                }
            }
        }
        Rectangle {
            objectName: "tabLine"
            readonly property Item under: names.count ? names.itemAt(page.all.findIndex(t => t.id === page.tab)) : null
            x: under ? under.x : 0; y: 44; width: under ? under.width : 0; height: 3; radius: 1.5; color: page.lk.text
            Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }
    }

    // ── the rows of the tab ──
    GridLayout {
        objectName: "sections"
        Layout.fillWidth: true
        columns: page.width >= 698 ? 2 : 1
        columnSpacing: 18; rowSpacing: 18
        Repeater {
            model: page.now ? page.now.sections : []
            Look.Section {
                id: section
                required property var modelData
                title: modelData.title
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                Repeater {
                    model: section.modelData.rows
                    Look.SettingRow {
                        id: line
                        required property var modelData
                        readonly property var it: page.does[modelData.id] || null
                        readonly property bool asks: modelData.kind === "ask"
                        property bool sure: false                 // asked once: the next press does it
                        objectName: "row-" + modelData.id
                        kind: modelData.kind === "switch" ? "switch" : "link"
                        label: modelData.name
                        note: sure ? "Press again to reset it: shape, size, pop-ups, calls and animations. Your island designs stay" : modelData.note
                        value: sure ? "Press again" : it && it.says ? it.says() : ""
                        valueColor: sure ? page.lk.bad : page.lk.textSoft
                        checked: !!it && !!it.on && it.on()
                        onToggled: on => it.set(on)
                        onPressed: { if (!asks) page.open(modelData.page); else if (sure) { sure = false; page.config.reset() } else { sure = true; calm.restart() } }
                        Timer { id: calm; interval: 4000; onTriggered: line.sure = false }
                    }
                }
            }
        }
    }
}
