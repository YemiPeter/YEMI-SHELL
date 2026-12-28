pragma Singleton
pragma ComponentBehavior: Bound
// From Quickintosh (GPL-3.0-or-later), services/WidgetState.qml @ assembled; see qi/NOTICE.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.qi.services

Singleton {
    id: root
    reloadableId: "widgetState"

    readonly property string filePath: Quickshell.env("HOME") + "/.config/yemi-shell/core/widgets.json"

    property alias snapDesktopIcons:widgetsAdapter.snapDesktopIcons
    property alias iconPositions: widgetsAdapter.iconPositions
    property alias desktopSort: widgetsAdapter.desktopSort
    property alias showHidden: widgetsAdapter.showHidden
    property alias showDesktopIcons: widgetsAdapter.showDesktopIcons
    property bool desktopResizing:false
    Timer{id:desktopResizeIdle;interval:180;onTriggered:root.desktopResizing=false}
    function resizeDesktopIcons(size){
        root.desktopResizing=true;desktopResizeIdle.restart()
        root.iconSize=Math.max(32,Math.min(128,Math.round(size)))
    }
    property alias iconSize: widgetsAdapter.iconSize
    property alias iconSpacing: widgetsAdapter.iconSpacing
    property alias widgetStyle: widgetsAdapter.widgetStyle
    readonly property color effectiveWidgetTint:AppearanceState.iconColor
    property alias widgetTint: widgetsAdapter.widgetTint
    readonly property int desktopOffsetX: 16
    readonly property int desktopOffsetY: 44

    Timer {
        id: reloadTimer
        interval: 100
        onTriggered: widgetsFile.reload()
    }

    Timer {
        id: writeTimer
        interval: 100
        onTriggered: widgetsFile.writeAdapter()
    }

    FileView {
        id: widgetsFile
        path: root.filePath
        watchChanges: true
        onFileChanged: reloadTimer.restart()
        onAdapterUpdated: writeTimer.restart()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) writeAdapter()
        }

        JsonAdapter {
            id: widgetsAdapter
            // YEMI-Shell: the widgets of attic/old-widgets, only kept in the file
            property list<var> desktop: []
            property list<var> notifCenter: []
            property bool snapDesktopIcons:true
            property list<var> iconPositions: []
            property string desktopSort: "name"
            property bool showHidden: false
            property bool showDesktopIcons:true
            property int iconSize:56
            property int iconSpacing:40
            property string widgetStyle:"auto"
            property string widgetTint:"#5589c9"
        }
    }

    function iconPosition(name) {
        for (var i = 0; i < root.iconPositions.length; i++) {
            if (root.iconPositions[i].name === name) return root.iconPositions[i]
        }
        return null
    }

    function setIconPosition(name, col, row) {
        var list = root.iconPositions.filter(function(p) { return p.name !== name })
        list.push({ name: name, col: col, row: row })
        root.iconPositions = list
    }

    function setIconPositions(entries) {
        root.iconPositions = entries
    }

    function renameIcon(oldName, newName) {
        var list = root.iconPositions.map(function(p) {
            return p.name === oldName ? { name: newName, col: p.col, row: p.row } : p
        })
        root.iconPositions = list
    }
}
