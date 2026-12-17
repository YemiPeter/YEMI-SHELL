pragma Singleton

import QtQuick
import "../../pill/Singletons" as PillS

// Adapter: today's entries from the shell's calendar (pill
// Singletons/Events.qml) under latto's Calendar API: [{ time, title }], at
// most six.
QtObject {
    id: root

    property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    readonly property var events: {
        PillS.Events.events;    // re-evaluate when the calendar changes
        return (PillS.Events.forDate(today) || []).slice(0, 6)
            .map(e => ({ time: e.time || "", title: e.text || "" }));
    }

    // Roll over at midnight.
    property Timer dayTimer: Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.today = Qt.formatDate(new Date(), "yyyy-MM-dd")
    }
}
