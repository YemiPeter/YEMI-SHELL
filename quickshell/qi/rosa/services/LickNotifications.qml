pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/LickNotifications.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import Quickshell
import QtQuick
import qs.qi.rosa.services
Singleton {
 readonly property bool consumePopups: IslandConfig.s("enabled") && IslandConfig.on("notif") && IslandConfig.s("eatPopups")
 function receive(n) { if (!IslandConfig.s("enabled") || !IslandConfig.on("notif")) return; NotifHistory.live=n; NotifHistory.add(n) }
}
