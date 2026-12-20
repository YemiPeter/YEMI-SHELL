// From Quickintosh (GPL-3.0-or-later), components/CFText.qml @ assembled; see qi/NOTICE.
import qs.qi.services as RenderPolicy
import Quickshell
import QtQuick
import qs.qi.services

Text {
    id: uitext
    property bool gray: false
    renderType: Text.NativeRendering
    renderTypeQuality: Text.VeryHighRenderTypeQuality
    font.family: "SF Pro Display"
    color: Theme.ink(uitext, gray)
    Behavior on color { ColorAnimation { duration:RenderPolicy.ShellMotion.duration(300) } }
}
