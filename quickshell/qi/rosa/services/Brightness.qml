pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/Brightness.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import qs.qi.services
Singleton{
 readonly property bool available:BrightnessController.available
 readonly property real value:BrightnessController.value
 readonly property string device:'display'
 function set(fraction){BrightnessController.set(fraction)}
 function change(delta){BrightnessController.change(delta)}
}
