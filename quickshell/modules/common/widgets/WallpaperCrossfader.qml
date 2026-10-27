pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property string source: ""
    property int fillMode: Image.PreserveAspectCrop
    property size sourceSize: Qt.size(0, 0)

    readonly property bool ready: img0.status === Image.Ready || img1.status === Image.Ready
    property bool hasLoadedOnce: false
    readonly property int activeIndex: internal.active

    QtObject {
        id: internal
        property int active: 0
        property int pending: -1
    }

    function _url(p: string): string {
        if (p === "") return ""
        return p.startsWith("file://") ? p : "file://" + p
    }

    function _finish(slot: int): void {
        internal.active = slot
        internal.pending = -1
    }

    Image {
        id: img0
        anchors.fill: parent
        fillMode: root.fillMode
        sourceSize: root.sourceSize
        asynchronous: true
        cache: false
        smooth: true
        opacity: internal.active === 0 ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 350; easing.type: Easing.InOutQuad } }

        onStatusChanged: {
            if (status === Image.Ready) {
                root.hasLoadedOnce = true
                if (internal.pending === 0) root._finish(0)
            }
        }
    }

    Image {
        id: img1
        anchors.fill: parent
        fillMode: root.fillMode
        sourceSize: root.sourceSize
        asynchronous: true
        cache: false
        smooth: true
        opacity: internal.active === 1 ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 350; easing.type: Easing.InOutQuad } }

        onStatusChanged: {
            if (status === Image.Ready) {
                root.hasLoadedOnce = true
                if (internal.pending === 1) root._finish(1)
            }
        }
    }

    onSourceChanged: {
        const url = root._url(root.source)
        if (url === "") return
        // Skip the initial binding; Component.onCompleted handles first load.
        if (!root.hasLoadedOnce && img0.source === "" && img1.source === "") return
        const target = internal.active === 0 ? 1 : 0
        internal.pending = target
        if (target === 0) img0.source = url
        else img1.source = url
    }

    Component.onCompleted: {
        const url = root._url(root.source)
        if (url !== "") {
            img0.source = url
            internal.active = 0
        }
    }
}
