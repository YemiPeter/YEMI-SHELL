pragma ComponentBehavior: Bound
// From Quickintosh (GPL-3.0-or-later), ui/lockscreen/LockStatusIndicators.qml @ assembled; see qi/NOTICE.

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.UPower
import qs.qi.components
import qs.qi.services

Row {
    id: root

    spacing: 18

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery && battery.isLaptopBattery && battery.ready

    readonly property real batPercentage: root.hasBattery ? battery.percentage : 1
    readonly property bool charging: battery && (battery.state === 1)

    readonly property string batteryIconName: {
        if (!root.hasBattery) return ""
        const level = (root.batPercentage > 0.95) ? "100" :
                    (root.batPercentage > 0.85) ? "090" :
                    (root.batPercentage > 0.75) ? "080" :
                    (root.batPercentage > 0.65) ? "070" :
                    (root.batPercentage > 0.55) ? "060" :
                    (root.batPercentage > 0.45) ? "050" :
                    (root.batPercentage > 0.35) ? "040" :
                    (root.batPercentage > 0.25) ? "030" :
                    (root.batPercentage > 0.15) ? "020" :
                    (root.batPercentage > 0.05) ? "010" : "000"
        return "battery/battery-" + level + (root.charging ? "-charging" : "") + ".svg"
    }

    Image {
        objectName: "lockNetworkIndicator"
        visible: SettingsPreferences.profile.showLockNetwork && NetworkManager.primaryLinkKind !== "offline"
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        source: (Quickshell.shellDir + "/qi") + "/assets/icons/lock-network/" + (NetworkManager.primaryLinkKind === "ethernet" ? "ethernet" : "wifi") + ".png"
        sourceSize: Qt.size(128, 128)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        layer.enabled: true
        layer.effect: MultiEffect { brightness: 1; shadowEnabled: true; shadowColor: "#80000000"; shadowBlur: 0.15; shadowVerticalOffset: 1 }
        Accessible.name: NetworkManager.primaryLinkKind === "ethernet" ? I18n.tr("Ethernet") : I18n.tr("Wi-Fi")
    }

    CFVI {
        visible: BluetoothState.enabled
        anchors.verticalCenter: parent.verticalCenter
        size: 20
        gray: true
        icon: "bluetooth/bluetooth.svg"
    }

    Row {
        visible: root.hasBattery
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        CFVI {
            anchors.verticalCenter: parent.verticalCenter
            size: 24
            gray: true
            icon: root.batteryIconName
        }

        CFText {
            anchors.verticalCenter: parent.verticalCenter
            gray: true
            font.pixelSize: 14
            text: root.hasBattery ? Math.round(root.batPercentage * 100) + "%" : ""
        }
    }
}
