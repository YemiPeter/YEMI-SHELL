// From Quickintosh (GPL-3.0-or-later), ui/settings/widgets/ConfigSwitch.qml @ assembled; see qi/NOTICE.
import QtQuick
import QtQuick.Layouts
import qs.qi.settingsapp
Item{
 id:root
 property alias text:control.label
 property alias description:control.description
 property alias checked:control.checked
 signal toggled(bool value)
 Layout.fillWidth:true;implicitHeight:control.implicitHeight
 SettingsRow{id:control;anchors.fill:parent;kind:'switch';separator:true;onToggled:value=>root.toggled(value)}
}
