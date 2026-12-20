// From Quickintosh (GPL-3.0-or-later), components/GallerySearchField.qml @ assembled; see qi/NOTICE.
import QtQuick
import qs.qi.services
TahoeField {
    id: control
    objectName: 'gallery-search-field'
    readonly property bool glassEnabled: RenderingState.glassEnabled && !Theme.compositorBlur && !Theme.gameMode
    background: Rectangle {
        objectName: 'gallery-search-background'
        radius: 9; antialiasing: true
        color: control.glassEnabled ? 'transparent' : Theme.isLight ? '#80ffffff' : '#272729'
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? Qt.rgba(Theme.accent.r,Theme.accent.g,Theme.accent.b,.75) : Theme.isLight ? '#30000000' : '#35ffffff'
    }
}
