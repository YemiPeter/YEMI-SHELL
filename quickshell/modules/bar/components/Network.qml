import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import Quickshell.Networking
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "../../pill" as PillGlyphs


// Clean Network indicator - No shadows, proper alignment
Item {
    id: root

    property var barWindow
    property string screenName
    
    readonly property var network: QsServices.Network
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property bool isEnabled: network?.wifiEnabled ?? false
    readonly property bool isConnected: network?.active !== null
    readonly property int signalStrength: isConnected ? network?.active?.strength : 0
    readonly property string networkName: isConnected ? (network?.active?.ssid ?? "Connected") : ""

    // ── Wired / USB-tethered (cable) connection ──────────────────────────
    // A phone sharing its connection over USB (or any cable link) shows up in
    // NetworkManager as a wired device. Surface it in the same pill so a cable
    // hotspot is visible instead of "No WiFi".
    readonly property var netDevices: (typeof Networking !== "undefined" && Networking && Networking.devices) ? Networking.devices.values : []
    readonly property var wiredDev: netDevices.find(d => d && d.type === DeviceType.Wired && d.connected) ?? null
    readonly property bool isWired: wiredDev !== null
    readonly property string wiredLabel: {
        if (!isWired) return ""
        const iface = String(wiredDev.name || "").toLowerCase()
        const isUsb = iface.indexOf("usb") >= 0 || iface.indexOf("rndis") >= 0
            || iface.indexOf("ncm") >= 0 || iface.indexOf("ecm") >= 0
        if (isUsb) return "USB tether"
        return "Wired"
    }

    
    implicitWidth: networkRow.implicitWidth
    implicitHeight: 20
    
    RowLayout {
        id: networkRow
        anchors.centerIn: parent
        spacing: 5
        
        // Connection icon (wired/USB takes precedence over WiFi)
        PillGlyphs.GlyphIcon {
            id: wiredIcon
            visible: isWired
            Layout.alignment: Qt.AlignVCenter
            width: 14
            height: 14
            name: "ethernet"
            color: isHovered ? QsSingletons.Theme.onGlow
                : Qt.rgba(QsSingletons.Theme.cream.r, QsSingletons.Theme.cream.g, QsSingletons.Theme.cream.b, 0.8)
        }

        // WiFi icon
        Text {
            id: wifiIcon
            visible: !isWired
            Layout.alignment: Qt.AlignVCenter
            
            text: {
                if (!isEnabled) return "󰖪"
                if (!isConnected) return "󰖪"
                if (signalStrength >= 75) return "󰤨"
                if (signalStrength >= 50) return "󰤥"
                if (signalStrength >= 25) return "󰤢"
                return "󰤟"
            }
            
            font.family: "Material Design Icons"
            font.pixelSize: 14
            
            color: {
                if (!isEnabled) return Qt.rgba(QsSingletons.Theme.cream.r, QsSingletons.Theme.cream.g, QsSingletons.Theme.cream.b, 0.3)
                if (!isConnected) return Qt.rgba(QsSingletons.Theme.cream.r, QsSingletons.Theme.cream.g, QsSingletons.Theme.cream.b, 0.4)
                if (isHovered) return QsSingletons.Theme.onGlow
                return Qt.rgba(QsSingletons.Theme.cream.r, QsSingletons.Theme.cream.g, QsSingletons.Theme.cream.b, 0.8)
            }
            
            Behavior on color { ColorAnimation { duration: 150 } }
            
            scale: isHovered ? 1.05 : 1.0
            Behavior on scale { NumberAnimation { duration: 100 } }
        }
        
        // Network name - simple text, no gradient overlay
        Text {
            id: networkText
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumWidth: 70
            
            text: {
                if (isWired) return wiredLabel
                if (!isEnabled) return "Off"
                if (!isConnected) return "No WiFi"
                return networkName
            }
            
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 10
            font.weight: (isWired || isConnected) ? Font.Medium : Font.Normal
            elide: Text.ElideRight
            
            color: {
                if (isWired) {
                    if (isHovered) return QsSingletons.Theme.cream
                    return Qt.rgba(QsSingletons.Theme.cream.r, QsSingletons.Theme.cream.g, QsSingletons.Theme.cream.b, 0.75)
                }
                if (!isEnabled || !isConnected) return Qt.rgba(QsSingletons.Theme.cream.r, QsSingletons.Theme.cream.g, QsSingletons.Theme.cream.b, 0.4)
                if (isHovered) return QsSingletons.Theme.cream
                return Qt.rgba(QsSingletons.Theme.cream.r, QsSingletons.Theme.cream.g, QsSingletons.Theme.cream.b, 0.75)
            }
            
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
    
    // Click handler
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        
        onClicked: {
            QsSingletons.PillState.toggleLink(root.screenName, "wifi")
        }
    }
}
