import QtQuick
import "../services"
import "../theme"

// Expanded island: a row of line-icon tabs with a dot under the active one, over one
// page per enabled tab. Pages blur, fade and rise in when they change.
Item {
    id: root

    // Animated by IslandWindow: blurred while closed, sharp once open.
    property real blur: 0
    layer.enabled: blur > 0.01
    layer.effect: BlurEffect { amount: root.blur }

    // Tab definitions: icon, name (for screen readers) and the page file in
    // components/tabs.
    readonly property var tabs: ({
        media: { icon: "music", label: "Media", file: "MediaTab.qml" },
        notifications: { icon: "bell", label: "Notifications", file: "NotificationsTab.qml" },
        stats: { icon: "stats", label: "Stats", file: "StatsTab.qml" },
        timers: { icon: "timer", label: "Timers", file: "TimersTab.qml" },
        clipboard: { icon: "clipboard", label: "Clipboard", file: "ClipboardTab.qml" },
        calendar: { icon: "calendar", label: "Calendar", file: "CalendarTab.qml" },
        overview: { icon: "grid", label: "Overview", file: "OverviewTab.qml" },
        settings: { icon: "settings", label: "Settings", file: "SettingsTab.qml" }
    })

    readonly property var enabledTabs: Settings.tabs.filter(name => tabs[name] !== undefined)

    // The monitor this island is on (set by IslandWindow), for the pill
    // surfaces the settings button opens.
    property string screenName: ""

    property string requestedTab: ""
    readonly property string activeTab: enabledTabs.includes(requestedTab) ? requestedTab : (enabledTabs[0] || "")
    readonly property int activeIndex: enabledTabs.indexOf(activeTab)

    function selectTab(name) {
        requestedTab = name;
    }

    // The tab row: thin line icons centred along the top, a dot under the
    // selected one (reference: ~/Pictures/notch-references/screenshots 17-19).
    // Settings is the last icon, so the way back to the pill stays one click away.
    Row {
        id: tabBar
        objectName: "islandTabRow"
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6

        Repeater {
            id: tabRepeater
            model: root.enabledTabs

            IslandTab {
                required property string modelData
                objectName: "islandTab_" + modelData
                icon: root.tabs[modelData].icon
                text: root.tabs[modelData].label
                selected: modelData === root.activeTab
                onActivated: root.requestedTab = modelData
            }
        }
    }

    Loader {
        id: page
        anchors.top: tabBar.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        source: root.activeTab !== "" ? "tabs/" + root.tabs[root.activeTab].file : ""
        transform: Translate { id: pageShift }
        onLoaded: pageIn.restart()

        property real blur: 0
        layer.enabled: blur > 0.01
        layer.effect: BlurEffect { amount: page.blur }
    }

    ParallelAnimation {
        id: pageIn
        NumberAnimation {
            target: page
            property: "blur"
            from: Theme.swapBlur
            to: 0
            duration: Theme.swapDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.smoothCurve
        }
        NumberAnimation {
            target: page.item
            property: "opacity"
            from: 0
            to: 1
            duration: 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.smoothCurve
        }
        NumberAnimation {
            target: pageShift
            property: "y"
            from: 10
            to: 0
            duration: 460
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.springCurve
        }
    }
}
