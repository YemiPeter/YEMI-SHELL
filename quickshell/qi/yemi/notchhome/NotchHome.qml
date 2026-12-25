// YEMI-Shell: rosa's island Home in the NotchBar design (docs/ISLAND-DASHBOARD.md), steps 1-6: the top row,
// the left column (now playing, month calendar), the middle column (weather, Up Next) and the right column
// (Claude usage ring, timer); and the Stats card (qi/yemi/notchstats/: rings, a graph, tiles) the island morphs into.
// `view` ("home" or "stats") is this page's; rosa's dashboard sizes its body from it (notchhome.js VIEWS)
// and passes `shown` (the dashboard is open): closing it resets the view, the reveal and the calendar.
//   Left:  one pill on a slightly lighter capsule naming the card shown (Home, Stats...).
//   Right: the battery pill and the reveal arrow. Settings (opens the Settings window), Stats (its card)
//          and the quick buttons (Wi-Fi, Bluetooth, Sound open that Settings page; Do not disturb; Lock)
//          hide behind the arrow: they slide out one by one when the cursor
//          comes near that corner and tuck back in after it leaves; a click on the arrow pins them out.
// Body, left column: now playing (the shell's active player, as the pill and media keys pick it) and the
// month calendar (today circled, a dot under days with an event from the pill's Events). Middle column:
// weather (rosa's WeatherState, handed in by rosa's dashboard as `weather`; Quickintosh's colour weather
// pictures) and Up Next (the pill's Events: the next three, a Join button for a meeting link). The
// Right column: the timer (rosa's Timers, handed in as `timers`, so a timer started here also counts down
// in rosa's resting island): 5m / 15m / 25m chips, then the countdown with pause and cancel, then
// "Time's up" with Dismiss. Above it, the Claude usage ring: the 5-hour session % and time left and the
// weekly %, read from the file scripts/claude-usage-statusline.sh saves when Claude Code runs it as its
// status line (no network, no credentials). Rosa's dashboard (IslandDashboard.qml,
// patched by qi/tools/qi-yemi.py) loads this as its page 0 while Flags.islandDashboard is on.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Widgets
import Quickshell.Io
import "notchhome.js" as NH
import "../../../services/repeats.js" as RP
import "../../../services" as QsServices
import "../../../modules/pill/Singletons" as PillS
import "../../../singletons" as QsSingletons
import "../notchstats" as NotchStats
import "../notchwidgets" as NotchWidgets
import "../islandstyle.js" as ST

Item {
    id: root

    // The Settings window took over: rosa closes the dashboard.
    signal settingsRequested()
    // A rosa page from the widget strip's cards (3 music, 5 camera, 7 clipboard, 14 storage...).
    signal pageRequested(int page)

    property real u: 1
    // Rosa's page frame starts 16 px down, but the island leaves 22 a side round this page: 6 more keeps
    // every view (Home, Stats, Calendar, the widget strip) 22 px from the top and the bottom alike (owner,
    // 2026-12-24: "the top padding is smaller than the bottom").
    transform: Translate { y: NH.FRAME_NUDGE }
    readonly property real rowH: NH.px(NH.HEADER, u)
    // Which card the island shows: "home" or "stats" (step 6). Rosa's dashboard follows it to morph.
    property string view: "home"
    readonly property string activeTab: view
    // The dashboard is open (rosa passes its own state; closing it only shrinks this page, never hides it).
    property bool shown: true
    readonly property bool active: visible && shown

    // the top row's pills are raised (the island's one design, owner 2026-12-24): lighter than the grey
    // island, each with a small shadow
    readonly property color capsule: ST.C.pill
    readonly property color selected: ST.C.pillHover
    readonly property color iconGrey: "#9b9ba1"
    readonly property string font: "Inter"

    readonly property var battery: UPower.displayDevice

    // ---- Step 2: smart reveal --------------------------------------------------------------
    // near: the cursor is in the zone around the right-hand corner (held a moment after it leaves).
    // pinned: the arrow was clicked. Both reset when the dashboard closes (this page hides).
    property bool near: false
    property bool pinned: false
    // held: the arrow closed them; hover does not reopen them until the cursor has left the corner.
    property bool held: false
    readonly property bool revealed: NH.revealed(pinned, near, held)
    // 0 (all tucked in) .. NH.HIDDEN.length (all out), driven by levelSweep; a closed dashboard jumps
    // straight back to 0 so it opens with the buttons already tucked in.
    property real revealLevel: 0
    onRevealedChanged: {
        levelSweep.stop();
        if (!root.active) { revealLevel = NH.levelFor(revealed); return; }
        levelSweep.to = NH.levelFor(revealed);
        levelSweep.start();
    }
    NumberAnimation { id: levelSweep; target: root; property: "revealLevel"; duration: NH.sweepMs() }
    onActiveChanged: if (!active) { leaveDelay.stop(); levelSweep.stop(); pinned = false; held = false; near = false; revealLevel = 0; root.showThisMonth(); root.pickedDay = ""; root.editingPlace = false; root.closeForm(); root.view = "home" }
    // Opening the dashboard re-reads Online Accounts (they sync on their own; this picks up the latest).
    onShownChanged: if (shown) QsServices.OnlineCalendars.refresh()

    // ---- Step 3: data for the left column ---------------------------------------------------
    readonly property var player: QsServices.Players.active
    readonly property bool playing: !!player && player.isPlaying === true
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string todayIso: NH.isoDate(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    property int viewYear: clock.date.getFullYear()
    property int viewMonth: clock.date.getMonth()
    function showThisMonth() { viewYear = clock.date.getFullYear(); viewMonth = clock.date.getMonth() }
    function stepMonth(delta) { const m = NH.shiftMonth(viewYear, viewMonth, delta); viewYear = m.year; viewMonth = m.month }
    readonly property var cells: NH.monthGrid(viewYear, viewMonth, todayIso)
    // The shell's own events and the ones from Online Accounts (Google, Microsoft, iCloud...).
    // The island's own repeating events laid out per date (services/repeats.js), as the reminders see them.
    readonly property var repeatWindow: RP.windowAround(clock.date)
    readonly property var allEvents: RP.expand(PillS.Events.events, repeatWindow.from, repeatWindow.to).concat(QsServices.OnlineCalendars.events)
    readonly property var eventDays: NH.eventDays(allEvents, cells)
    // the wallpaper's colour, as everywhere on the island (docs/ISLAND-TODO.md); text on it is ST.C.ink
    readonly property color accent: QsSingletons.Theme.vermLit

    // ---- Step 4: data for the middle column -------------------------------------------------
    // Rosa's dashboard hands in its weather service (tempC, description, weatherCode, isDay, city,
    // available, forecast[0].tempMax/tempMin).
    property var weather: null
    readonly property url weatherArt: weather && weather.available
        ? Qt.resolvedUrl("../../island-shelf/icons/weather/" + NH.weatherIcon(weather.weatherCode, weather.isDay)) : ""
    // The place typed by the owner ("" = automatic, from the internet connection); edited from the place line.
    readonly property string typedPlace: String(QsSingletons.Flags.islandWeatherPlace || "")
    property bool editingPlace: false
    // A text box is open: rosa's dashboard lets Esc through to it instead of closing (qi-yemi rosanotchtyping).
    readonly property bool typing: editingPlace || formOpen

    // ---- C2/C4: the add / edit event form on the Calendar card -----------------------------------
    property bool formOpen: false
    property var formItem: null          // the schedule item being edited, or null for a new event
    property bool formAllDay: false
    property int formRemind: 15
    property string formRepeat: ""       // "", "daily", "weekly", "monthly"
    property string formCalendar: ""     // "" = this computer (the shell's own events), else a calendar's uid
    property string formError: ""
    property string formDay: ""
    function openForm(item) {
        formItem = item || null;
        formDay = item ? item.date : (pickedDay || todayIso);
        formAllDay = !!item && item.time === "";
        formRemind = item ? item.remind : 15;
        formRepeat = item ? (item.repeat || "") : "";
        formCalendar = item ? item.calendarUid : "";
        formError = "";
        formTitle.text = item ? item.title : "";
        formStart.text = item && item.time ? item.time : "";
        formEnd.text = item && item.endTime ? item.endTime : "";
        formOpen = true;
        formTitle.input.forceActiveFocus();
    }
    function closeForm() { formOpen = false; formItem = null; formError = "" }
    function saveForm() {
        const f = { title: formTitle.text, allDay: formAllDay, time: formStart.text, endTime: formEnd.text };
        formError = NH.formError(f);
        if (formError) return;
        const title = String(formTitle.text).trim();
        const time = formAllDay ? "" : NH.parseTime(formStart.text);
        const end = formAllDay ? "" : NH.parseTime(formEnd.text);
        const item = formItem;
        if (formCalendar === "") {
            if (item) PillS.Events.update(item.id, { time: time, endTime: end, text: NH.withLink(title, item.link), remind: formRemind, repeat: formRepeat });
            else PillS.Events.add(formDay, "", time, end, title, formRemind, formRepeat);
        } else {
            QsServices.OnlineCalendars.write({ action: item ? "edit" : "add", calendar: formCalendar, uid: item ? item.uid : "",
                                               title: title, date: formDay, allDay: formAllDay, time: time, endTime: end,
                                               remind: formRemind, repeat: item ? "" : formRepeat });
        }
        closeForm();
    }
    function deleteEvent(item) {
        if (!item || !item.editable) return;
        if (item.calendarUid === "") PillS.Events.remove(item.id);
        else QsServices.OnlineCalendars.write({ action: "delete", calendar: item.calendarUid, uid: item.uid });
    }
    function startPlaceEdit() { placeInput.text = typedPlace; editingPlace = true; placeInput.forceActiveFocus(); placeInput.selectAll() }
    function savePlace(text) { QsSingletons.Flags.islandWeatherPlace = NH.cleanPlace(text); editingPlace = false }
    readonly property var today: weather && weather.forecast && weather.forecast.length ? weather.forecast[0] : null
    readonly property int nowMinutes: clock.date.getHours() * 60 + clock.date.getMinutes()
    readonly property var upcoming: NH.upNext(allEvents, todayIso, nowMinutes, 3)
    // Polish: a tapped calendar day shows its own events in Up Next; tap it again (or today) to go back.
    property string pickedDay: ""
    readonly property var dayList: pickedDay ? NH.dayEvents(allEvents, pickedDay, 3) : upcoming

    // ---- Step 5: data for the right column --------------------------------------------------
    // Rosa's Timers (start, soonest, left, progress, toggle, cancel, dismiss), handed in by rosa's dashboard.
    property var timers: null
    readonly property var timer: timers ? timers.soonest : null
    readonly property string timerState: NH.timerState(timer)
    // Timers.now ticks only while a timer runs; reading it keeps the countdown live.
    readonly property real timerLeft: timers && timer ? (timers.now, timers.left(timer)) : 0

    // ---- Step 5: the Claude usage ring --------------------------------------------------------
    property string usageFile: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/yemi-shell/claude-usage.json"
    FileView {
        id: usageReader
        path: root.usageFile
        watchChanges: true
        blockLoading: false
        printErrors: false
        onFileChanged: reload()
    }
    readonly property var usage: (clock.date, NH.usageView(usageReader.loaded ? usageReader.text() : "", Date.now() / 1000))
    readonly property color claudeOrange: "#d97757"

    // ---- the Stats card ------------------------------------------------------------------------
    // The owner's mix (2026-12-24): qi/yemi/notchstats/NotchStats.qml reads the machine itself
    // (scripts/stats-probe.py) only while it shows. `resources` is still handed in by rosa's dashboard
    // but no longer watched.
    property var resources: null
    readonly property bool statsShown: active && view === "stats"

    // Opens the Settings window, on a page for the quick buttons (notchhome.js SETTINGS_PAGE); the
    // dashboard closes as the window takes over.
    function openSettings(id) {
        const page = NH.settingsPage(id);
        if (page === null) return;
        Quickshell.execDetached(page === "" ? ["bash", Quickshell.shellDir + "/scripts/open-settings.sh"]
                                            : ["bash", Quickshell.shellDir + "/scripts/open-settings.sh", page]);
        root.settingsRequested();
    }
    Timer { id: leaveDelay; interval: NH.HIDE_DELAY; onTriggered: root.near = false }
    // The zone sits behind the buttons, so a button sliding under a still cursor takes the hover from it
    // (owner's bug, 2026-12-23: the buttons went out and in on their own). The cursor on the zone or on
    // the button row counts as near.
    readonly property bool cursorNear: nearHover.hovered || checksHover.hovered
    // React to the combined value, not to each handler: inside a handler's own hoveredChanged the
    // combined binding was still the old value, so moving from the zone onto a button read "not near"
    // and started the close timer under a still cursor (owner's bug, traced live 2026-12-23).
    onCursorNearChanged: nearHoverChanged()
    function nearHoverChanged() {
        if (cursorNear) { leaveDelay.stop(); near = true }
        // Closed by the arrow: leaving just forgets it (no delay, nothing to tuck in, never a reopen).
        else if (held) { leaveDelay.stop(); near = false; held = false }
        else leaveDelay.restart()
    }
    readonly property bool hasBattery: !!battery && battery.isLaptopBattery

    component Glyph: Shape {
        id: glyph
        property string name
        property color tint: "white"
        property real size: 14
        // Filled shapes (play, pause, previous, next) instead of an outline.
        property bool filled: false
        width: size
        height: size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: glyph.filled ? "transparent" : glyph.tint
            strokeWidth: glyph.filled ? 0 : 2
            fillColor: glyph.filled ? glyph.tint : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            scale: Qt.size(glyph.size / 24, glyph.size / 24)
            PathSvg { path: NH.ICONS[glyph.name] || "" }
        }
    }

    // C2/C4: a choice in the event form (reminder, calendar, all day).
    component FormChip: Rectangle {
        id: chip
        property string label
        property bool selected: false
        property color dot: "transparent"
        signal picked()
        height: NH.px(24, root.u)
        width: chipRow.implicitWidth + NH.px(18, root.u)
        radius: height / 2
        color: selected ? root.accent : chipHov.hovered ? root.selected : root.capsule
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: NH.px(5, root.u)
            Rectangle { visible: chip.dot.a > 0; anchors.verticalCenter: parent.verticalCenter; width: NH.px(7, root.u); height: width; radius: width / 2; color: chip.dot }
            Text { text: chip.label; color: chip.selected ? ST.C.ink : "white"; font.family: root.font; font.pixelSize: NH.px(ST.T.sm, root.u); font.weight: Font.DemiBold }
        }
        HoverHandler { id: chipHov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: chip.picked() }
    }

    // C2/C4: a one-line text box in the event form.
    component FormField: Rectangle {
        id: field
        property alias input: fieldInput
        property alias text: fieldInput.text
        property string placeholder
        signal submitted()
        height: NH.px(28, root.u)
        radius: height / 2
        color: root.capsule
        border.width: fieldInput.activeFocus ? 1 : 0
        border.color: root.accent
        TextInput {
            id: fieldInput
            anchors.fill: parent
            anchors.leftMargin: NH.px(11, root.u)
            anchors.rightMargin: NH.px(11, root.u)
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            color: "white"
            font.family: root.font
            font.pixelSize: NH.px(ST.T.md, root.u)
            onAccepted: field.submitted()
            Keys.onEscapePressed: event => { event.accepted = true; root.closeForm() }
        }
        Text {
            anchors.left: fieldInput.left
            anchors.verticalCenter: parent.verticalCenter
            visible: fieldInput.text === ""
            text: field.placeholder
            color: "#6e6e75"
            font.family: root.font
            font.pixelSize: NH.px(ST.T.md, root.u)
        }
    }

    component RoundButton: Rectangle {
        id: button
        property string icon
        property string name
        property real glyphRotation: 0
        // Lit while its card is the one shown (Stats).
        property bool lit: false
        signal activated()
        objectName: name
        height: root.rowH
        width: height
        radius: height / 2
        color: hover.hovered || lit ? root.selected : root.capsule
        Behavior on color { ColorAnimation { duration: 140 } }
        RectangularShadow { anchors.fill: parent; z: -1; radius: height / 2; offset.y: NH.px(2, root.u); blur: NH.px(8, root.u); color: "#b3000000" }
        Glyph {
            anchors.centerIn: parent
            name: button.icon
            size: NH.px(14, root.u)
            tint: hover.hovered || button.lit ? "white" : root.iconGrey
            rotation: button.glyphRotation
            Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: button.activated() }
    }

    // A button that hides behind the arrow: its slot opens to the button's width (plus the gap) when
    // the reveal level reaches it, and the button slides in from the arrow's side.
    component HiddenSlot: Item {
        id: slot
        property int order: 0
        property alias icon: slotButton.icon
        property alias name: slotButton.name
        property alias lit: slotButton.lit
        // Out whatever the reveal does (the Home button that took a card button's place).
        property bool staysOut: false
        signal activated()
        readonly property bool shown: NH.shownAt(root.revealLevel, order) || staysOut
        objectName: name + "Slot"
        height: root.rowH
        width: shown ? root.rowH + NH.px(6, root.u) : 0
        clip: true
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        RoundButton {
            id: slotButton
            x: slot.shown ? 0 : NH.px(12, root.u)
            opacity: slot.shown ? 1 : 0
            enabled: slot.shown
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on opacity { NumberAnimation { duration: 160 } }
            onActivated: slot.activated()
        }
    }

    // ---- Top row --------------------------------------------------------------------------
    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.rowH
        // the widget strip has no top row: its own tab row is under the island (rosa's notchNav)
        visible: root.view !== "widgets"

        // Tabs (left). Only Home for now; more come with later steps.
        Rectangle {
            objectName: "notchTabs"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: root.rowH
            width: tabRow.implicitWidth + 2 * NH.px(3, root.u)
            radius: height / 2
            color: root.capsule
            RectangularShadow { anchors.fill: parent; z: -1; radius: height / 2; offset.y: NH.px(2, root.u); blur: NH.px(8, root.u); color: "#b3000000" }

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: NH.px(4, root.u)

                // One pill naming the card shown: Home, Stats (Wi-Fi, Bluetooth, Sound once their cards
                // exist). The way back Home is the button on the right that took the tapped one's place.
                Rectangle {
                    id: cardTab
                    objectName: "notchTab"
                    readonly property var meta: NH.viewMeta(root.view)
                    height: root.rowH - 2 * NH.px(3, root.u)
                    width: cardRow.implicitWidth + 2 * NH.px(11, root.u)
                    radius: height / 2
                    clip: true
                    color: root.selected
                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    Row {
                        id: cardRow
                        x: NH.px(11, root.u)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: NH.px(6, root.u)
                        Glyph { objectName: "notchTabIcon"; anchors.verticalCenter: parent.verticalCenter; name: cardTab.meta.icon; size: NH.px(14, root.u) }
                        Text {
                            objectName: "notchTabName"
                            anchors.verticalCenter: parent.verticalCenter
                            text: cardTab.meta.name
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.lg, root.u)
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }

        // The zone around the right-hand corner: the cursor in it brings the hidden buttons out.
        Item {
            id: nearZone
            objectName: "notchNearZone"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: checks.width + NH.px(90, root.u)
            height: root.rowH + NH.px(28, root.u)
            HoverHandler { id: nearHover }
        }

        // Check buttons (right): battery pill, then the hidden ones, then the reveal arrow.
        Row {
            id: checks
            objectName: "notchChecks"
            HoverHandler { id: checksHover }
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Rectangle {
                objectName: "notchBattery"
                visible: root.hasBattery
                height: root.rowH
                anchors.verticalCenter: parent.verticalCenter
                width: batteryRow.implicitWidth + 2 * NH.px(11, root.u)
                radius: height / 2
                color: root.capsule
                RectangularShadow { anchors.fill: parent; z: -1; radius: height / 2; offset.y: NH.px(2, root.u); blur: NH.px(8, root.u); color: "#b3000000" }
                Row {
                    id: batteryRow
                    anchors.centerIn: parent
                    spacing: NH.px(6, root.u)
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: NH.px(21, root.u)
                        height: NH.px(11, root.u)
                        Rectangle {
                            id: cell
                            width: parent.width - NH.px(2, root.u)
                            height: parent.height
                            radius: NH.px(3, root.u)
                            color: "transparent"
                            border.width: Math.max(1, NH.px(1.2, root.u))
                            border.color: root.iconGrey
                            Rectangle {
                                readonly property real level: root.hasBattery ? Math.max(0, Math.min(1, root.battery.percentage > 1 ? root.battery.percentage / 100 : root.battery.percentage)) : 0
                                x: NH.px(2, root.u)
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height - NH.px(4, root.u)
                                width: Math.max(0, (parent.width - NH.px(4, root.u)) * level)
                                radius: NH.px(1.5, root.u)
                                color: root.hasBattery && root.battery.state === UPowerDeviceState.Charging ? "#4ade80" : (level <= 0.15 ? "#f87171" : "white")
                            }
                        }
                        Rectangle {
                            anchors.left: cell.right
                            anchors.leftMargin: NH.px(0.5, root.u)
                            anchors.verticalCenter: parent.verticalCenter
                            width: NH.px(1.5, root.u)
                            height: NH.px(4, root.u)
                            radius: width / 2
                            color: root.iconGrey
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: NH.batteryLabel(root.hasBattery, root.hasBattery ? root.battery.percentage : 0)
                        color: "white"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.md, root.u)
                        font.weight: Font.DemiBold
                    }
                }
            }

            Item { width: NH.px(6, root.u); height: 1; visible: root.hasBattery }

            // Behind the arrow, farthest first in this row (they come out nearest the arrow first:
            // Settings, Stats, Calendar, Wi-Fi, Bluetooth, Sound, Do not disturb, Lock; notchhome.js HIDDEN).
            HiddenSlot {
                order: 7
                name: "notchLock"
                icon: "lock"
                onActivated: {
                    Quickshell.execDetached(["bash", (Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")) + "/hypr/scripts/lock.sh"]);
                    root.settingsRequested();
                }
            }
            HiddenSlot {
                order: 6
                name: "notchDnd"
                icon: "dnd"
                lit: QsSingletons.Flags.dnd === true
                onActivated: QsSingletons.Flags.dnd = !QsSingletons.Flags.dnd
            }
            HiddenSlot { order: 5; name: "notchSound"; icon: "sound"; onActivated: root.openSettings("sound") }
            HiddenSlot { order: 4; name: "notchBluetooth"; icon: "bluetooth"; onActivated: root.openSettings("bluetooth") }
            HiddenSlot { order: 3; name: "notchWifi"; icon: "wifi"; onActivated: root.openSettings("wifi") }

            // Calendar (C1): the big calendar card; on it this button is Home.
            HiddenSlot {
                order: 2
                name: "notchCalendarButton"
                icon: NH.slotIcon("calendar", root.view)
                staysOut: NH.slotStaysOut("calendar", root.view)
                onActivated: root.view = NH.slotTarget("calendar", root.view)
            }

            // Stats: rings, a graph and tiles (qi/yemi/notchstats/); the island morphs into its card.
            // On Stats this button is Home (it stays out), and takes the island back.
            HiddenSlot {
                order: 1
                name: "notchStats"
                icon: NH.slotIcon("stats", root.view)
                staysOut: NH.slotStaysOut("stats", root.view)
                onActivated: root.view = NH.slotTarget("stats", root.view)
            }

            // Settings: opens the Settings window (the shell's settings overview), not a card.
            HiddenSlot {
                order: 0
                name: "notchSettings"
                icon: "settings"
                onActivated: root.openSettings("settings")
            }

            // Reveal arrow: points left while the buttons hide, turns to point right once they are out;
            // a click pins them out (or tucks them back in).
            RoundButton {
                id: arrow
                name: "notchReveal"
                icon: "chevronLeft"
                glyphRotation: root.revealed ? 180 : 0
                onActivated: { const t = NH.arrowTap(root.revealed); root.pinned = t.pinned; root.held = t.held; root.near = true }
            }
        }
    }

    // ---- Body ------------------------------------------------------------------------------
    Item {
        id: body
        objectName: "notchBody"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: root.view === "widgets" ? parent.top : header.bottom
        anchors.topMargin: root.view === "widgets" ? 0 : NH.px(14, root.u)
        anchors.bottom: parent.bottom

      // Home (steps 3-5).
      Item {
        id: homeBody
        objectName: "notchHomeBody"
        anchors.fill: parent
        visible: root.view === "home"

        // Layout A (owner, 2026-12-24): Home in the island's one design (the Widget Strip's): every part
        // on its own lifted card, 10 px apart, its content 10 px inside (notchhome.js HOME_CARDS).
        readonly property real pad: NH.px(NH.CARD_PAD, root.u)
        readonly property real gap: NH.px(NH.CARD_GAP, root.u)
        readonly property real colL: NH.px(NH.HOME_COLS.left, root.u)
        readonly property real colM: NH.px(NH.HOME_COLS.middle, root.u)
        readonly property real topH: NH.px(NH.HOME_ROWS.top, root.u)      // music and weather cards
        readonly property real halfH: (height - gap) / 2                    // the Claude and timer cards
        Item {
            id: homeCards
            objectName: "notchHomeCards"
            anchors.fill: parent
            NotchWidgets.LiftCard { objectName: "notchCardMusic"; u: root.u; x: 0; y: 0; width: homeBody.colL; height: homeBody.topH }
            NotchWidgets.LiftCard { objectName: "notchCardMonth"; u: root.u; x: 0; y: homeBody.topH + homeBody.gap; width: homeBody.colL; height: homeBody.height - y }
            NotchWidgets.LiftCard { objectName: "notchCardWeather"; u: root.u; x: homeBody.colL + homeBody.gap; y: 0; width: homeBody.colM; height: homeBody.topH }
            NotchWidgets.LiftCard { objectName: "notchCardUpNext"; u: root.u; x: homeBody.colL + homeBody.gap; y: homeBody.topH + homeBody.gap; width: homeBody.colM; height: homeBody.height - y }
            NotchWidgets.LiftCard { objectName: "notchCardClaude"; u: root.u; x: homeBody.colL + homeBody.colM + 2 * homeBody.gap; y: 0; width: homeBody.width - x; height: homeBody.halfH }
            NotchWidgets.LiftCard { objectName: "notchCardTimer"; u: root.u; x: homeBody.colL + homeBody.colM + 2 * homeBody.gap; y: homeBody.halfH + homeBody.gap; width: homeBody.width - x; height: homeBody.halfH }
        }

        // Left column: now playing, then the month calendar.
        Column {
            id: leftColumn
            objectName: "notchLeft"
            anchors.left: parent.left
            anchors.leftMargin: homeBody.pad
            anchors.top: parent.top
            anchors.topMargin: homeBody.pad
            width: homeBody.colL - 2 * homeBody.pad
            // the calendar starts inside the month card
            spacing: homeBody.gap + 2 * homeBody.pad

            // Now playing.
            Item {
                id: nowPlaying
                objectName: "notchNowPlaying"
                width: parent.width
                height: homeBody.topH - 2 * homeBody.pad

                ClippingRectangle {
                    id: art
                    width: NH.px(50, root.u)
                    height: width
                    radius: NH.px(10, root.u)
                    color: "#2a1f3d"
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#e05fa8" }
                            GradientStop { position: 1; color: "#8b5cf6" }
                        }
                    }
                    Image {
                        anchors.fill: parent
                        source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(NH.px(92, root.u), NH.px(92, root.u))
                        visible: status === Image.Ready
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        visible: !(root.player && root.player.trackArtUrl)
                        width: NH.px(14, root.u); height: width; radius: width / 2
                        color: "#f5f5f5"
                    }
                }

                Column {
                    anchors.left: art.right
                    anchors.leftMargin: NH.px(12, root.u)
                    anchors.right: wave.left
                    anchors.rightMargin: NH.px(8, root.u)
                    anchors.verticalCenter: art.verticalCenter
                    spacing: NH.px(2, root.u)
                    Text {
                        objectName: "notchTrackTitle"
                        width: parent.width
                        text: NH.trackTitle(root.player)
                        color: "white"
                        elide: Text.ElideRight
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.lg, root.u)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        objectName: "notchTrackArtist"
                        width: parent.width
                        text: NH.trackArtist(root.player)
                        visible: text !== ""
                        color: root.iconGrey
                        elide: Text.ElideRight
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.md, root.u)
                    }
                }

                // A small waveform: four bars that move only while music plays and the page is shown.
                Row {
                    id: wave
                    objectName: "notchWave"
                    anchors.right: parent.right
                    anchors.verticalCenter: art.verticalCenter
                    spacing: NH.px(2.5, root.u)
                    Repeater {
                        model: [0.55, 1.0, 0.7, 0.85]
                        delegate: Item {
                            required property real modelData
                            required property int index
                            width: NH.px(3, root.u)
                            height: NH.px(18, root.u)
                            Rectangle {
                                id: bar
                                anchors.bottom: parent.bottom
                                width: parent.width
                                radius: width / 2
                                color: root.accent
                                opacity: root.playing ? 1 : 0.45
                                height: parent.height * (root.playing ? modelData : 0.3)
                                SequentialAnimation on height {
                                    running: root.playing && root.active
                                    loops: Animation.Infinite
                                    NumberAnimation { to: bar.parent.height * 0.25; duration: 260 + index * 70; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: bar.parent.height * modelData; duration: 300 + index * 50; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                }

                // Previous, play/pause, next.
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    spacing: NH.px(22, root.u)
                    Repeater {
                        model: [
                            { name: "notchPrev", icon: "previous", big: false },
                            { name: "notchPlay", icon: root.playing ? "pause" : "play", big: true },
                            { name: "notchNext", icon: "next", big: false }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            objectName: modelData.name
                            anchors.verticalCenter: parent.verticalCenter
                            width: modelData.big ? NH.px(34, root.u) : NH.px(26, root.u)
                            height: width
                            radius: width / 2
                            color: modelData.big ? (controlHover.hovered ? "#3a3a3f" : root.selected) : (controlHover.hovered ? root.selected : "transparent")
                            opacity: root.player ? 1 : 0.4
                            Glyph {
                                anchors.centerIn: parent
                                name: modelData.icon
                                size: modelData.big ? NH.px(15, root.u) : NH.px(14, root.u)
                                filled: true
                            }
                            HoverHandler { id: controlHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                enabled: !!root.player
                                onTapped: {
                                    const p = root.player;
                                    if (modelData.name === "notchPrev") p.previous();
                                    else if (modelData.name === "notchNext") p.next();
                                    else p.togglePlaying();
                                }
                            }
                        }
                    }
                }
            }

            // Month calendar.
            Item {
                id: calendar
                objectName: "notchCalendar"
                width: parent.width
                height: homeBody.height - homeBody.topH - homeBody.gap - 2 * homeBody.pad

                Text {
                    id: monthTitle
                    objectName: "notchMonthTitle"
                    anchors.left: parent.left
                    anchors.top: parent.top
                    height: NH.px(24, root.u)
                    verticalAlignment: Text.AlignVCenter
                    text: NH.monthTitle(root.viewYear, root.viewMonth)
                    color: titleHover.hovered ? "#c8c8ce" : "white"
                    font.family: root.font
                    font.pixelSize: NH.px(ST.T.lg, root.u)
                    font.weight: Font.DemiBold
                    // C1: the month title opens the big Calendar card.
                    HoverHandler { id: titleHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.view = "calendar" }
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: monthTitle.verticalCenter
                    spacing: NH.px(6, root.u)
                    Repeater {
                        model: [{ name: "notchMonthPrev", icon: "chevronLeft", step: -1 }, { name: "notchMonthNext", icon: "chevronRight", step: 1 }]
                        delegate: Rectangle {
                            required property var modelData
                            objectName: modelData.name
                            width: NH.px(22, root.u); height: width; radius: width / 2
                            color: monthHover.hovered ? root.selected : root.capsule
                            Glyph { anchors.centerIn: parent; name: modelData.icon; size: NH.px(12, root.u); tint: root.iconGrey }
                            HoverHandler { id: monthHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.stepMonth(modelData.step) }
                        }
                    }
                }

                Grid {
                    id: grid
                    objectName: "notchMonthGrid"
                    anchors.top: monthTitle.bottom
                    anchors.topMargin: NH.px(6, root.u)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    columns: 7
                    readonly property real cellW: width / 7
                    readonly property real cellH: NH.px(NH.HOME_ROWS.cell, root.u)

                    Repeater {
                        model: NH.WEEKDAYS
                        delegate: Text {
                            required property string modelData
                            width: grid.cellW
                            height: NH.px(18, root.u)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            color: "#6e6e75"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.xs, root.u)
                            font.weight: Font.DemiBold
                        }
                    }
                    Repeater {
                        model: root.cells
                        delegate: Item {
                            required property var modelData
                            objectName: modelData.isToday ? "notchToday" : ""
                            width: grid.cellW
                            height: grid.cellH
                            Rectangle {
                                anchors.centerIn: parent
                                width: NH.px(21, root.u); height: width; radius: width / 2
                                color: modelData.isToday ? root.accent : dayHover.hovered ? root.capsule : "transparent"
                                border.width: modelData.iso === root.pickedDay ? NH.px(1.5, root.u) : 0
                                border.color: root.accent
                                objectName: modelData.iso === root.pickedDay ? "notchPickedDay" : ""
                            }
                            HoverHandler { id: dayHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                objectName: "notchDayTap" + modelData.iso
                                onTapped: root.pickedDay = NH.pickDay(root.pickedDay, modelData.iso, root.todayIso)
                            }
                            Text {
                                anchors.centerIn: parent
                                text: modelData.day
                                color: modelData.isToday ? ST.C.ink : modelData.inMonth ? ST.C.text : ST.C.textOff
                                font.family: root.font
                                font.pixelSize: NH.px(ST.T.md, root.u)
                                font.weight: modelData.isToday ? Font.Bold : Font.Medium
                            }
                            Rectangle {
                                objectName: root.eventDays[modelData.iso] ? "notchEventDot" : ""
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: NH.px(0.5, root.u)
                                width: NH.px(3.5, root.u); height: width; radius: width / 2
                                color: root.accent
                                visible: !!root.eventDays[modelData.iso] && !modelData.isToday
                            }
                        }
                    }
                }
            }
        }

        // Middle column: weather, then Up Next.
        Column {
            id: middleColumn
            objectName: "notchMiddle"
            anchors.left: leftColumn.right
            anchors.leftMargin: 2 * homeBody.pad + homeBody.gap
            anchors.top: parent.top
            anchors.topMargin: homeBody.pad
            width: homeBody.colM - 2 * homeBody.pad
            // Up Next starts inside its own card
            spacing: Math.max(NH.px(6, root.u), homeBody.topH + homeBody.gap - weatherCol.height)

            // Weather.
            Column {
                id: weatherCol
                objectName: "notchWeather"
                width: parent.width
                spacing: NH.px(2, root.u)
                Row {
                    spacing: NH.px(6, root.u)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; name: "cloudSun"; size: NH.px(13, root.u); tint: root.iconGrey }
                    Text {
                        text: "Weather"
                        color: "#e8e8ec"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.lg, root.u)
                        font.weight: Font.DemiBold
                    }
                }
                Row {
                    topPadding: NH.px(4, root.u)
                    spacing: NH.px(8, root.u)
                    Image {
                        objectName: "notchWeatherArt"
                        anchors.verticalCenter: parent.verticalCenter
                        width: NH.px(34, root.u); height: width
                        source: root.weatherArt
                        sourceSize: Qt.size(NH.px(68, root.u), NH.px(68, root.u))
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        visible: root.weatherArt != "" && status !== Image.Error
                    }
                    Text {
                        objectName: "notchTemp"
                        anchors.verticalCenter: parent.verticalCenter
                        text: NH.tempLabel(root.weather ? root.weather.tempC : 0, !!root.weather && root.weather.available === true)
                        color: "white"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.d2, root.u)
                        font.weight: Font.DemiBold
                    }
                }
                Text {
                    objectName: "notchCondition"
                    text: root.weather && root.weather.available ? String(root.weather.description || "") : "Weather unavailable"
                    color: "white"
                    font.family: root.font
                    font.pixelSize: NH.px(ST.T.lg, root.u)
                    font.weight: Font.DemiBold
                }
                // The place (owner, 2026-12-23): a guessed one says "(auto)"; tap to type the real one.
                Item {
                    width: parent.width
                    height: NH.px(24, root.u)
                    Row {
                        objectName: "notchPlace"
                        visible: !root.editingPlace
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        spacing: NH.px(4, root.u)
                        Glyph { anchors.verticalCenter: parent.verticalCenter; name: "mapPin"; size: NH.px(11, root.u); tint: placeHover.hovered ? "white" : root.iconGrey }
                        Text {
                            objectName: "notchWeatherLine"
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - NH.px(15, root.u)
                            elide: Text.ElideRight
                            text: NH.weatherLine(NH.cityLabel(root.weather ? root.weather.city : "", root.typedPlace),
                                                 root.today ? root.today.tempMax : null, root.today ? root.today.tempMin : null) || "Set location"
                            color: placeHover.hovered ? "#c8c8ce" : "#7c7c84"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.sm, root.u)
                        }
                        HoverHandler { id: placeHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.startPlaceEdit() }
                    }
                    Rectangle {
                        objectName: "notchPlaceEditor"
                        visible: root.editingPlace
                        anchors.fill: parent
                        radius: height / 2
                        color: root.capsule
                        border.width: 1
                        border.color: root.accent
                        TextInput {
                            id: placeInput
                            objectName: "notchPlaceInput"
                            anchors.fill: parent
                            anchors.leftMargin: NH.px(10, root.u)
                            anchors.rightMargin: NH.px(26, root.u)
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            selectByMouse: true
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.md, root.u)
                            onAccepted: root.savePlace(text)
                            Keys.onEscapePressed: event => { event.accepted = true; root.editingPlace = false }
                        }
                        // The fallback close (owner, 2026-12-23): cancels like Esc.
                        Rectangle {
                            objectName: "notchPlaceClose"
                            anchors.right: parent.right
                            anchors.rightMargin: NH.px(4, root.u)
                            anchors.verticalCenter: parent.verticalCenter
                            width: NH.px(18, root.u); height: width; radius: width / 2
                            color: placeCloseHover.hovered ? root.selected : "transparent"
                            Glyph { anchors.centerIn: parent; name: "x"; size: NH.px(11, root.u); tint: placeCloseHover.hovered ? "white" : root.iconGrey }
                            HoverHandler { id: placeCloseHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.editingPlace = false }
                        }
                        Text {
                            anchors.left: placeInput.left
                            anchors.verticalCenter: parent.verticalCenter
                            visible: placeInput.text === ""
                            text: "City, or empty for automatic"
                            color: "#6e6e75"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.md, root.u)
                        }
                    }
                }
            }

            // Up Next.
            Column {
                objectName: "notchUpNext"
                width: parent.width
                spacing: NH.px(10, root.u)
                Row {
                    spacing: NH.px(6, root.u)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; name: "calendarDays"; size: NH.px(13, root.u); tint: root.iconGrey }
                    Text {
                        objectName: "notchUpNextTitle"
                        text: root.pickedDay ? NH.dayTitle(root.pickedDay, root.todayIso) : "Up Next"
                        color: "#e8e8ec"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.lg, root.u)
                        font.weight: Font.DemiBold
                    }
                }
                Text {
                    objectName: "notchNothingNext"
                    visible: root.dayList.length === 0
                    text: root.pickedDay ? "Nothing on this day" : "Nothing coming up"
                    color: "#7c7c84"
                    font.family: root.font
                    font.pixelSize: NH.px(ST.T.md, root.u)
                }
                Repeater {
                    model: root.dayList
                    delegate: Item {
                        required property var modelData
                        required property int index
                        objectName: "notchEvent" + index
                        width: parent.width
                        height: NH.px(36, root.u)
                        Rectangle {
                            width: NH.px(3, root.u)
                            height: parent.height
                            radius: width / 2
                            color: modelData.colour
                        }
                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: NH.px(10, root.u)
                            anchors.right: join.visible ? join.left : parent.right
                            anchors.rightMargin: NH.px(8, root.u)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: NH.px(1, root.u)
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: modelData.title
                                color: "white"
                                font.family: root.font
                                font.pixelSize: NH.px(ST.T.lg, root.u)
                                font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: modelData.when
                                color: "#7c7c84"
                                font.family: root.font
                                font.pixelSize: NH.px(ST.T.sm, root.u)
                            }
                        }
                        Rectangle {
                            id: join
                            objectName: "notchJoin" + index
                            visible: modelData.link !== ""
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: NH.px(24, root.u)
                            width: joinRow.implicitWidth + NH.px(20, root.u)
                            radius: height / 2
                            color: joinHover.hovered ? "#2fbf5f" : "#22a34f"
                            Row {
                                id: joinRow
                                anchors.centerIn: parent
                                spacing: NH.px(5, root.u)
                                Glyph { anchors.verticalCenter: parent.verticalCenter; name: "video"; size: NH.px(12, root.u) }
                                Text {
                                    text: "Join"
                                    color: "white"
                                    font.family: root.font
                                    font.pixelSize: NH.px(ST.T.md, root.u)
                                    font.weight: Font.DemiBold
                                }
                            }
                            HoverHandler { id: joinHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Qt.openUrlExternally(modelData.link) }
                        }
                    }
                }
            }
        }

        // Right column: the timer.
        Column {
            id: rightColumn
            objectName: "notchRight"
            anchors.left: middleColumn.right
            anchors.leftMargin: 2 * homeBody.pad + homeBody.gap
            anchors.right: parent.right
            anchors.rightMargin: homeBody.pad
            anchors.top: parent.top
            anchors.topMargin: homeBody.pad
            spacing: NH.px(10, root.u)

            // Claude usage: the session ring, session time left, weekly %.
            Column {
                objectName: "notchClaude"
                width: parent.width
                spacing: NH.px(8, root.u)
                // fills the Claude card, so the timer starts inside its own card
                height: homeBody.halfH + homeBody.gap - rightColumn.spacing
                Row {
                    spacing: NH.px(6, root.u)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u273B"
                        color: root.claudeOrange
                        font.pixelSize: NH.px(ST.T.lg, root.u)
                    }
                    Text {
                        text: "Claude"
                        color: "#e8e8ec"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.lg, root.u)
                        font.weight: Font.DemiBold
                    }
                }
                Text {
                    objectName: "notchClaudeEmpty"
                    visible: !root.usage.available
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: "No usage data yet"
                    color: "#7c7c84"
                    font.family: root.font
                    font.pixelSize: NH.px(ST.T.sm, root.u)
                }
                Row {
                    visible: root.usage.available
                    spacing: NH.px(12, root.u)
                    Item {
                        id: ring
                        objectName: "notchClaudeRing"
                        width: NH.px(64, root.u)
                        height: width
                        readonly property real pct: root.usage.session >= 0 ? root.usage.session : 0
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: root.capsule
                                strokeWidth: NH.px(5, root.u)
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.width / 2 - NH.px(3.5, root.u); radiusY: radiusX; startAngle: -90; sweepAngle: 360 }
                            }
                            ShapePath {
                                strokeColor: root.claudeOrange
                                strokeWidth: NH.px(5, root.u)
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.width / 2 - NH.px(3.5, root.u); radiusY: radiusX; startAngle: -90; sweepAngle: 360 * ring.pct / 100 }
                            }
                        }
                        Text {
                            objectName: "notchClaudePct"
                            anchors.centerIn: parent
                            text: root.usage.session >= 0 ? root.usage.session + "%" : "--"
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.xl, root.u)
                            font.weight: Font.DemiBold
                        }
                    }
                    Column {
                        anchors.verticalCenter: ring.verticalCenter
                        spacing: NH.px(1, root.u)
                        Text {
                            text: "Session"
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.lg, root.u)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            objectName: "notchClaudeLeft"
                            text: root.usage.sessionLeft || ""
                            color: "#7c7c84"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.md, root.u)
                        }
                    }
                }
                Text {
                    objectName: "notchClaudeWeekly"
                    visible: root.usage.available && root.usage.weekly >= 0
                    text: "Weekly " + root.usage.weekly + "%"
                    color: "#7c7c84"
                    font.family: root.font
                    font.pixelSize: NH.px(ST.T.md, root.u)
                }
            }

            Row {
                spacing: NH.px(6, root.u)
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: "timer"; size: NH.px(13, root.u); tint: root.iconGrey }
                Text {
                    text: "Timer"
                    color: "#e8e8ec"
                    font.family: root.font
                    font.pixelSize: NH.px(ST.T.lg, root.u)
                    font.weight: Font.DemiBold
                }
            }

            // No timer: the quick chips.
            Row {
                objectName: "notchTimerChips"
                visible: root.timerState === "idle"
                spacing: NH.px(6, root.u)
                Repeater {
                    model: NH.TIMER_CHIPS
                    delegate: Rectangle {
                        required property int modelData
                        objectName: "notchTimer" + modelData
                        height: NH.px(26, root.u)
                        width: chipText.implicitWidth + NH.px(22, root.u)
                        radius: height / 2
                        color: chipHover.hovered ? root.selected : root.capsule
                        opacity: root.timers ? 1 : 0.4
                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: NH.chipLabel(modelData)
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.md, root.u)
                            font.weight: Font.DemiBold
                        }
                        HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            enabled: !!root.timers
                            onTapped: root.timers.start(modelData * 60, NH.chipLabel(modelData))
                        }
                    }
                }
            }

            // A timer: the countdown, its progress, pause/resume and cancel (or Dismiss once it rings).
            Column {
                objectName: "notchTimerRunning"
                visible: root.timerState !== "idle"
                width: parent.width
                spacing: NH.px(8, root.u)
                Text {
                    objectName: "notchTimerText"
                    text: root.timerState === "ringing" ? "Time's up" : NH.countdown(root.timerLeft)
                    color: root.timerState === "ringing" ? "#fb923c" : "white"
                    font.family: root.font
                    font.pixelSize: NH.px(root.timerState === "ringing" ? ST.T.xl : ST.T.d1, root.u)
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
                Rectangle {
                    width: parent.width
                    height: NH.px(4, root.u)
                    radius: height / 2
                    color: root.capsule
                    visible: root.timerState !== "ringing"
                    Rectangle {
                        height: parent.height
                        radius: height / 2
                        color: root.accent
                        width: parent.width * (root.timers && root.timer ? (root.timers.now, root.timers.progress(root.timer)) : 0)
                    }
                }
                Row {
                    spacing: NH.px(6, root.u)
                    Rectangle {
                        objectName: "notchTimerToggle"
                        visible: root.timerState !== "ringing"
                        height: NH.px(26, root.u)
                        width: toggleText.implicitWidth + NH.px(22, root.u)
                        radius: height / 2
                        color: toggleHover.hovered ? root.selected : root.capsule
                        Text {
                            id: toggleText
                            anchors.centerIn: parent
                            text: root.timerState === "paused" ? "Resume" : "Pause"
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.md, root.u)
                            font.weight: Font.DemiBold
                        }
                        HoverHandler { id: toggleHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.timers.toggle(root.timer.id) }
                    }
                    Rectangle {
                        objectName: "notchTimerStop"
                        height: NH.px(26, root.u)
                        width: root.timerState === "ringing" ? dismissText.implicitWidth + NH.px(22, root.u) : height
                        radius: height / 2
                        color: stopHover.hovered ? "#3a2222" : root.capsule
                        Glyph { anchors.centerIn: parent; visible: root.timerState !== "ringing"; name: "x"; size: NH.px(12, root.u); tint: root.iconGrey }
                        Text {
                            id: dismissText
                            anchors.centerIn: parent
                            visible: root.timerState === "ringing"
                            text: "Dismiss"
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.md, root.u)
                            font.weight: Font.DemiBold
                        }
                        HoverHandler { id: stopHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: root.timerState === "ringing" ? root.timers.dismiss(root.timer.id) : root.timers.cancel(root.timer.id)
                        }
                    }
                }
            }
        }
      }

      // C1 (owner, 2026-12-23): the Calendar card: a big month and the picked day's schedule.
      Item {
        id: calendarBody
        objectName: "notchCalendarBody"
        anchors.fill: parent
        visible: root.view === "calendar"
        readonly property string day: root.pickedDay || root.todayIso
        readonly property var schedule: NH.daySchedule(root.allEvents, day)
        // Weather on the Calendar card (owner, 2026-12-23): the picked day's forecast, and the forecast days
        // marked in the grid (the weather service gives 7 days).
        readonly property var forecast: root.weather && root.weather.forecast ? root.weather.forecast : []
        readonly property var dayWx: NH.dayWeather(forecast, day)
        readonly property var wxDays: NH.forecastMap(forecast)
        // Today reads like Home (the weather now), other days their forecast (owner's find, 2026-12-23).
        readonly property var condFn: root.weather && typeof root.weather._conditionFor === "function" ? root.weather._conditionFor : null
        readonly property var look: NH.dayLook(dayWx, day === root.todayIso, root.weather, condFn)
        function gridLook(iso) {
            return NH.dayLook(NH.dayWeather(forecast, iso), iso === root.todayIso, root.weather, null);
        }

        // Layout B (owner, 2026-12-25): three lifted cards: the month; the date tile with the day's weather;
        // the day's plan. The form for a new or edited event takes the whole right column (the date card
        // steps aside). notchhome.js CAL_CARDS.
        readonly property real pad: NH.px(NH.CARD_PAD, root.u)
        readonly property real gap: NH.px(NH.CARD_GAP, root.u)
        readonly property real monthW: NH.px(NH.CAL_CARDS.month, root.u)
        readonly property real tileH: root.formOpen ? 0 : NH.px(NH.CAL_CARDS.tile, root.u)
        readonly property real rightX: monthW + gap
        Item {
            objectName: "notchCalendarCards"
            anchors.fill: parent
            NotchWidgets.LiftCard { objectName: "notchCardBigMonth"; u: root.u; width: calendarBody.monthW; height: parent.height }
            NotchWidgets.LiftCard { objectName: "notchCardDate"; u: root.u; visible: !root.formOpen; x: calendarBody.rightX; width: parent.width - x; height: calendarBody.tileH }
            NotchWidgets.LiftCard { objectName: "notchCardPlan"; u: root.u; x: calendarBody.rightX; y: root.formOpen ? 0 : calendarBody.tileH + calendarBody.gap; width: parent.width - x; height: parent.height - y }
        }

        Item {
            id: bigMonth
            objectName: "notchBigMonth"
            anchors.left: parent.left
            anchors.leftMargin: calendarBody.pad
            anchors.top: parent.top
            anchors.topMargin: calendarBody.pad
            anchors.bottom: parent.bottom
            anchors.bottomMargin: calendarBody.pad
            width: calendarBody.monthW - 2 * calendarBody.pad

            Text {
                id: bigTitle
                anchors.left: parent.left
                anchors.top: parent.top
                height: NH.px(24, root.u)
                verticalAlignment: Text.AlignVCenter
                text: NH.monthTitle(root.viewYear, root.viewMonth)
                color: "white"
                font.family: root.font
                font.pixelSize: NH.px(ST.T.xl, root.u)
                font.weight: Font.DemiBold
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: bigTitle.verticalCenter
                spacing: NH.px(6, root.u)
                Repeater {
                    model: [{ name: "notchBigPrev", icon: "chevronLeft", step: -1 }, { name: "notchBigNext", icon: "chevronRight", step: 1 }]
                    delegate: Rectangle {
                        required property var modelData
                        objectName: modelData.name
                        width: NH.px(24, root.u); height: width; radius: width / 2
                        color: bigArrowHover.hovered ? root.selected : root.capsule
                        Glyph { anchors.centerIn: parent; name: modelData.icon; size: NH.px(13, root.u); tint: root.iconGrey }
                        HoverHandler { id: bigArrowHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.stepMonth(modelData.step) }
                    }
                }
            }

            Grid {
                id: bigGrid
                anchors.top: bigTitle.bottom
                anchors.topMargin: NH.px(6, root.u)
                anchors.left: parent.left
                anchors.right: parent.right
                columns: 7
                readonly property real cellW: width / 7
                readonly property real cellH: NH.px(34, root.u)
                Repeater {
                    model: NH.WEEKDAYS
                    delegate: Text {
                        required property string modelData
                        width: bigGrid.cellW
                        height: NH.px(20, root.u)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData
                        color: "#6e6e75"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.sm, root.u)
                        font.weight: Font.DemiBold
                    }
                }
                Repeater {
                    model: root.cells
                    delegate: Item {
                        required property var modelData
                        objectName: "notchBigDay" + modelData.iso
                        readonly property bool isDay: modelData.iso === calendarBody.day
                        width: bigGrid.cellW
                        height: bigGrid.cellH
                        Rectangle {
                            anchors.centerIn: parent
                            width: NH.px(28, root.u); height: width; radius: width / 2
                            color: modelData.isToday ? root.accent : bigDayHover.hovered ? root.capsule : "transparent"
                            border.width: parent.isDay && !modelData.isToday ? NH.px(1.5, root.u) : 0
                            border.color: root.accent
                        }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.day
                            color: modelData.isToday ? ST.C.ink : modelData.inMonth ? ST.C.text : ST.C.textOff
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.lg, root.u)
                            font.weight: modelData.isToday || parent.isDay ? Font.Bold : Font.Medium
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: NH.px(1, root.u)
                            width: NH.px(4, root.u); height: width; radius: width / 2
                            color: root.accent
                            visible: !!root.eventDays[modelData.iso]
                        }
                        Image {
                            objectName: calendarBody.wxDays[modelData.iso] !== undefined ? "notchDayWx" + modelData.iso : ""
                            visible: calendarBody.wxDays[modelData.iso] !== undefined
                            // hugs the date's top-right, clear of today's circle
                            anchors.left: parent.horizontalCenter
                            anchors.leftMargin: NH.px(9, root.u)
                            anchors.top: parent.top
                            width: NH.px(13, root.u); height: width
                            source: visible ? Qt.resolvedUrl("../../island-shelf/icons/weather/" + NH.weatherIcon(calendarBody.gridLook(modelData.iso).code, calendarBody.gridLook(modelData.iso).isDay)) : ""
                            sourceSize: Qt.size(NH.px(26, root.u), NH.px(26, root.u))
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            opacity: modelData.inMonth ? 1 : 0.5
                        }
                        HoverHandler { id: bigDayHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: {
                                root.pickedDay = modelData.iso === root.todayIso ? "" : modelData.iso;
                                // A grey day: the start of the grid is last month, the end is next month.
                                if (!modelData.inMonth) root.stepMonth(modelData.day > 15 ? -1 : 1);
                            }
                        }
                    }
                }
            }
        }

        // The picked day's schedule.
        Item {
            id: schedulePane
            objectName: "notchSchedule"
            anchors.left: bigMonth.right
            anchors.leftMargin: 2 * calendarBody.pad + calendarBody.gap
            anchors.right: parent.right
            anchors.rightMargin: calendarBody.pad
            anchors.top: parent.top
            anchors.topMargin: calendarBody.pad
            anchors.bottom: parent.bottom
            anchors.bottomMargin: calendarBody.pad

            Text {
                id: scheduleTitle
                objectName: "notchScheduleTitle"
                anchors.left: parent.left
                anchors.top: parent.top
                // inside the plan card, under the date card
                anchors.topMargin: calendarBody.tileH > 0 ? calendarBody.tileH + calendarBody.gap : 0
                height: NH.px(24, root.u)
                verticalAlignment: Text.AlignVCenter
                text: NH.dayTitle(calendarBody.day, root.todayIso)
                color: "white"
                font.family: root.font
                font.pixelSize: NH.px(ST.T.xl, root.u)
                font.weight: Font.DemiBold
            }
            // Online Accounts (owner, 2026-12-23): sign in to Google, Microsoft, iCloud (CalDAV)... there,
            // and their calendars show here. Opens the system's own sign-in window; the dashboard closes.
            // C2: a new event on the picked day.
            Rectangle {
                objectName: "notchAddEvent"
                anchors.right: accountsButton.left
                anchors.rightMargin: NH.px(6, root.u)
                anchors.verticalCenter: scheduleTitle.verticalCenter
                visible: !root.formOpen
                width: NH.px(26, root.u); height: width; radius: width / 2
                color: addHover.hovered ? root.accent : root.capsule
                Glyph { anchors.centerIn: parent; name: "plus"; size: NH.px(13, root.u); tint: addHover.hovered ? ST.C.ink : "white" }
                HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.openForm(null) }
            }
            Rectangle {
                id: accountsButton
                objectName: "notchAccounts"
                visible: !root.formOpen
                anchors.right: parent.right
                anchors.verticalCenter: scheduleTitle.verticalCenter
                height: NH.px(26, root.u)
                width: accountsRow.implicitWidth + NH.px(22, root.u)
                radius: height / 2
                color: accountsHover.hovered ? root.selected : root.capsule
                Row {
                    id: accountsRow
                    anchors.centerIn: parent
                    spacing: NH.px(6, root.u)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; name: "calendar"; size: NH.px(12, root.u); tint: accountsHover.hovered ? "white" : root.iconGrey }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Accounts"
                        color: "white"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.md, root.u)
                        font.weight: Font.DemiBold
                    }
                }
                HoverHandler { id: accountsHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { QsServices.OnlineCalendars.openAccounts(); root.settingsRequested() } }
            }
            // The form's buttons sit in the title row, so a long form can never push them off the card.
            Row {
                id: formButtons
                visible: root.formOpen
                anchors.right: parent.right
                anchors.verticalCenter: scheduleTitle.verticalCenter
                spacing: NH.px(6, root.u)
                FormChip { objectName: "notchFormCancel"; label: "Cancel"; height: NH.px(26, root.u); onPicked: root.closeForm() }
                FormChip { objectName: "notchFormSave"; label: root.formItem ? "Save" : "Add"; selected: true; height: NH.px(26, root.u); onPicked: root.saveForm() }
            }
            // The day's weather, like Home's but a little smaller (owner, 2026-12-23).
            Row {
                id: dayWeatherRow
                objectName: "notchDayWeather"
                visible: !!calendarBody.dayWx && !root.formOpen
                // the day's weather on the right of the date card
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: Math.max(0, (calendarBody.tileH - 2 * calendarBody.pad - height) / 2)
                height: visible ? NH.px(32, root.u) : 0
                spacing: NH.px(8, root.u)
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: NH.px(28, root.u); height: width
                    objectName: "notchDayWxArt"
                    source: calendarBody.look ? Qt.resolvedUrl("../../island-shelf/icons/weather/" + NH.weatherIcon(calendarBody.look.code, calendarBody.look.isDay)) : ""
                    sourceSize: Qt.size(NH.px(56, root.u), NH.px(56, root.u))
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                Text {
                    objectName: "notchDayTemp"
                    anchors.verticalCenter: parent.verticalCenter
                    text: NH.dayTemp(calendarBody.dayWx, calendarBody.day === root.todayIso,
                                     root.weather ? root.weather.tempC : 0, !!root.weather && root.weather.available === true)
                    color: "white"
                    font.family: root.font
                    font.pixelSize: NH.px(ST.T.d1, root.u)
                    font.weight: Font.DemiBold
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: NH.px(1, root.u)
                    Text {
                        objectName: "notchDayWeatherText"
                        text: calendarBody.look ? calendarBody.look.condition : ""
                        visible: text !== ""
                        color: "white"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.md, root.u)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        objectName: "notchDayHiLo"
                        text: calendarBody.dayWx ? NH.weatherLine("", calendarBody.dayWx.hi, calendarBody.dayWx.lo) : ""
                        color: "#7c7c84"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.sm, root.u)
                    }
                }
            }
            Text {
                id: scheduleCount
                anchors.left: parent.left
                anchors.top: scheduleTitle.bottom
                objectName: "notchFormError"
                color: root.formOpen && root.formError ? "#f87171" : "#7c7c84"
                text: root.formOpen ? (root.formError || (root.formItem ? "Edit event" : "New event"))
                    : calendarBody.schedule.length === 0 ? "Nothing scheduled"
                    : calendarBody.schedule.length === 1 ? "1 event" : calendarBody.schedule.length + " events"
                font.family: root.font
                font.pixelSize: NH.px(ST.T.md, root.u)
            }
            // The day tile (owner's reference, 2026-12-23): the picked day at the far right of the schedule.
            Rectangle {
                id: dayTileCard
                objectName: "notchDayTile"
                readonly property var t: NH.dayTile(calendarBody.day)
                visible: !root.formOpen && !!t
                // the left of the date card (the card itself is drawn behind)
                anchors.left: parent.left
                anchors.top: parent.top
                width: NH.px(96, root.u)
                height: Math.max(0, calendarBody.tileH - 2 * calendarBody.pad)
                color: "transparent"
                // month and year on one line, the big day, the weekday: stacked from the left (layout B)
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: NH.px(6, root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    Row {
                        spacing: NH.px(6, root.u)
                        Text {
                            objectName: "notchTileMonth"
                            text: dayTileCard.t ? dayTileCard.t.month : ""
                            color: "#d4a84b"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.sm, root.u)
                            font.weight: Font.Bold
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: NH.px(0.8, root.u)
                        }
                        Text {
                            text: dayTileCard.t ? dayTileCard.t.year : ""
                            color: "#6e6e75"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.sm, root.u)
                        }
                    }
                    Text {
                        objectName: "notchTileDay"
                        text: dayTileCard.t ? dayTileCard.t.day : ""
                        color: "white"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.d3, root.u)
                        font.weight: Font.Bold
                        lineHeight: 0.95
                    }
                    Text {
                        objectName: "notchTileWeekday"
                        text: dayTileCard.t ? dayTileCard.t.weekday : ""
                        color: "#8a8a92"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.sm, root.u)
                        font.weight: Font.Medium
                    }
                }
            }
            ListView {
                objectName: "notchScheduleList"
                visible: !root.formOpen
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: scheduleCount.bottom
                anchors.topMargin: NH.px(12, root.u)
                anchors.bottom: parent.bottom
                clip: true
                spacing: NH.px(10, root.u)
                boundsBehavior: Flickable.StopAtBounds
                model: calendarBody.schedule
                delegate: Item {
                    required property var modelData
                    required property int index
                    id: schedItem
                    objectName: "notchScheduleItem" + index
                    width: ListView.view.width
                    height: NH.px(40, root.u)
                    // C4: edit and delete show on hover; delete asks once ("Delete?").
                    property bool confirming: false
                    HoverHandler { id: itemHover; onHoveredChanged: if (!hovered) schedItem.confirming = false }
                    Rectangle {
                        width: NH.px(3, root.u)
                        height: parent.height
                        radius: width / 2
                        color: modelData.colour
                    }
                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: NH.px(12, root.u)
                        anchors.right: schedJoin.visible ? schedJoin.left : itemActions.visible ? itemActions.left : parent.right
                        anchors.rightMargin: NH.px(8, root.u)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: NH.px(2, root.u)
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: modelData.title
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.lg, root.u)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: modelData.range
                            color: "#7c7c84"
                            font.family: root.font
                            font.pixelSize: NH.px(ST.T.md, root.u)
                        }
                    }
                    Rectangle {
                        id: schedJoin
                        visible: modelData.link !== ""
                        anchors.right: itemActions.visible ? itemActions.left : parent.right
                        anchors.rightMargin: itemActions.visible ? NH.px(6, root.u) : 0
                        anchors.verticalCenter: parent.verticalCenter
                        height: NH.px(26, root.u)
                        // Beside the day tile it is a round camera button (where Join goes is decided later).
                        width: dayTileCard.visible ? height : schedJoinRow.implicitWidth + NH.px(20, root.u)
                        radius: height / 2
                        color: schedJoinHover.hovered ? "#22c55e" : "#16a34a"
                        Row {
                            id: schedJoinRow
                            anchors.centerIn: parent
                            spacing: NH.px(5, root.u)
                            Glyph { anchors.verticalCenter: parent.verticalCenter; name: "video"; size: NH.px(12, root.u) }
                            Text { visible: !dayTileCard.visible; text: "Join"; color: "white"; font.family: root.font; font.pixelSize: NH.px(ST.T.md, root.u); font.weight: Font.DemiBold }
                        }
                        HoverHandler { id: schedJoinHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Qt.openUrlExternally(modelData.link) }
                    }
                    Row {
                        id: itemActions
                        objectName: "notchItemActions" + index
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: NH.px(4, root.u)
                        visible: modelData.editable && (itemHover.hovered || schedItem.confirming)
                        Rectangle {
                            objectName: "notchEditEvent" + index
                            visible: !schedItem.confirming
                            width: NH.px(24, root.u); height: width; radius: width / 2
                            color: editHover.hovered ? root.selected : root.capsule
                            Glyph { anchors.centerIn: parent; name: "pencil"; size: NH.px(11, root.u); tint: "white" }
                            HoverHandler { id: editHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.openForm(modelData) }
                        }
                        Rectangle {
                            objectName: "notchDeleteEvent" + index
                            height: NH.px(24, root.u)
                            width: schedItem.confirming ? delText.implicitWidth + NH.px(18, root.u) : height
                            radius: height / 2
                            color: schedItem.confirming ? "#dc2626" : delHover.hovered ? "#7f1d1d" : root.capsule
                            Glyph { visible: !schedItem.confirming; anchors.centerIn: parent; name: "trash"; size: NH.px(11, root.u); tint: "white" }
                            Text { id: delText; visible: schedItem.confirming; anchors.centerIn: parent; text: modelData.repeat ? "Delete all?" : "Delete?"; color: "white"; font.family: root.font; font.pixelSize: NH.px(ST.T.sm, root.u); font.weight: Font.DemiBold }
                            HoverHandler { id: delHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: { if (schedItem.confirming) { schedItem.confirming = false; root.deleteEvent(modelData) } else schedItem.confirming = true } }
                        }
                    }
                    // A repeating synced event: changed in its own calendar app, not here.
                    Text {
                        visible: !modelData.editable && itemHover.hovered
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Repeats · edit it in its calendar"
                        color: "#6e6e75"
                        font.family: root.font
                        font.pixelSize: NH.px(ST.T.sm, root.u)
                    }
                }
            }
            // C2/C4: the add / edit form, in place of the list; it scrolls if it is ever taller than the card.
            Flickable {
                id: formView
                objectName: "notchEventFormView"
                visible: root.formOpen
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: scheduleCount.bottom
                anchors.topMargin: NH.px(10, root.u)
                anchors.bottom: parent.bottom
                clip: true
                contentHeight: eventForm.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
            Column {
                id: eventForm
                objectName: "notchEventForm"
                visible: root.formOpen
                width: formView.width
                spacing: NH.px(8, root.u)
                FormField {
                    id: formTitle
                    objectName: "notchFormTitle"
                    width: parent.width
                    placeholder: "Title"
                    onSubmitted: root.saveForm()
                    input.KeyNavigation.tab: root.formAllDay ? null : formStart.input
                }
                Row {
                    spacing: NH.px(6, root.u)
                    FormChip { objectName: "notchFormAllDay"; label: "All day"; selected: root.formAllDay; anchors.verticalCenter: parent.verticalCenter; onPicked: root.formAllDay = !root.formAllDay }
                    FormField { id: formStart; objectName: "notchFormStart"; visible: !root.formAllDay; width: NH.px(84, root.u); placeholder: "9:30"; onSubmitted: root.saveForm(); input.KeyNavigation.tab: formEnd.input }
                    Text { visible: !root.formAllDay; anchors.verticalCenter: parent.verticalCenter; text: "–"; color: "#7c7c84"; font.family: root.font; font.pixelSize: NH.px(ST.T.md, root.u) }
                    FormField { id: formEnd; objectName: "notchFormEnd"; visible: !root.formAllDay; width: NH.px(84, root.u); placeholder: "10:30"; onSubmitted: root.saveForm(); input.KeyNavigation.tab: formTitle.input }
                }
                Text { text: "Reminder"; color: "#7c7c84"; font.family: root.font; font.pixelSize: NH.px(ST.T.sm, root.u); font.weight: Font.DemiBold }
                Flow {
                    width: parent.width
                    spacing: NH.px(5, root.u)
                    Repeater {
                        model: NH.REMIND_CHOICES
                        delegate: FormChip {
                            required property int modelData
                            objectName: "notchFormRemind" + modelData
                            label: NH.remindLabel(modelData)
                            selected: root.formRemind === modelData
                            onPicked: root.formRemind = modelData
                        }
                    }
                }
                Text { visible: !root.formItem || root.formCalendar === ""; text: "Repeat"; color: "#7c7c84"; font.family: root.font; font.pixelSize: NH.px(ST.T.sm, root.u); font.weight: Font.DemiBold }
                Flow {
                    visible: !root.formItem || root.formCalendar === ""
                    width: parent.width
                    spacing: NH.px(5, root.u)
                    Repeater {
                        model: RP.REPEATS
                        delegate: FormChip {
                            required property string modelData
                            objectName: "notchFormRepeat" + (modelData || "never")
                            label: RP.repeatLabel(modelData)
                            selected: root.formRepeat === modelData
                            onPicked: root.formRepeat = modelData
                        }
                    }
                }
                Text { visible: !root.formItem; text: "Calendar"; color: "#7c7c84"; font.family: root.font; font.pixelSize: NH.px(ST.T.sm, root.u); font.weight: Font.DemiBold }
                Flow {
                    visible: !root.formItem
                    width: parent.width
                    spacing: NH.px(5, root.u)
                    FormChip { objectName: "notchFormCalLocal"; label: "This computer"; selected: root.formCalendar === ""; onPicked: root.formCalendar = "" }
                    Repeater {
                        model: QsServices.OnlineCalendars.writableCalendars
                        delegate: FormChip {
                            required property var modelData
                            required property int index
                            objectName: "notchFormCal" + index
                            label: modelData.name
                            dot: modelData.colour || "transparent"
                            selected: root.formCalendar === modelData.uid
                            onPicked: root.formCalendar = modelData.uid
                        }
                    }
                }
            }
            }
        }
      }

      // Stats: the owner's mix of rings, a graph and tiles (qi/yemi/notchstats/).
      Item {
        id: statsBody
        objectName: "notchStatsBody"
        anchors.fill: parent
        visible: root.view === "stats"
        NotchStats.NotchStats {
            id: statsCard
            anchors.fill: parent
            shown: root.statsShown
            u: root.u
            family: root.font
        }
      }

      // The widget strip (owner, 2026-12-24: Toppnotch's card layout): one row of cards.
      Loader {
        objectName: "notchWidgetsBody"
        anchors.fill: parent
        active: root.view === "widgets"
        visible: active
        // by URL, so Home loads without the strip's services (its tests use fakes)
        source: Qt.resolvedUrl("../notchwidgets/WidgetStrip.qml")
        onLoaded: {
            item.home = root;
            item.u = Qt.binding(() => root.u);
            item.active = Qt.binding(() => root.active && root.view === "widgets");
            item.pageRequested.connect(page => root.pageRequested(page));
            item.viewRequested.connect(v => { root.view = v });
        }
      }
    }
}
