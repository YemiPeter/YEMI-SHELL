// From Quickintosh (GPL-3.0-or-later), components/IconTreatment.qml @ assembled; see qi/NOTICE.
import QtQuick
import qs.qi.services
ShaderEffect{
 property var source
 readonly property color lowColor:AppearanceState.iconLow
 readonly property color highColor:AppearanceState.iconHigh
 readonly property real treatment:AppearanceState.treatment
 readonly property real strength:AppearanceState.strength
 fragmentShader:Qt.resolvedUrl('icon-style.frag.qsb')
}
