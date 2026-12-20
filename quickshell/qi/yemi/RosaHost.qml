// YEMI-written. Hosts rosa's island (Quickintosh's default island, qi/RosaIntegration.qml) when
// Flags.islandKind is "rosa". Rosa's own window floats over apps (exclusiveZone -1), so this
// keeps the island's reserved strip at the top of each screen, the same 32 px as the notch
// (docs/ISLAND.md item 1: windows start below the island, it grows over them when open).
import QtQuick
import Quickshell
import Quickshell.Wayland
import ".." as QiTop

Scope {
    id: root

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 1
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 32
            WlrLayershell.namespace: "quickshell:rosa-reserve"
            WlrLayershell.layer: WlrLayer.Bottom
            mask: Region {}
        }
    }

    QiTop.RosaIntegration {
        id: integration
        enabled: true
    }

    // Island keys and IPC open rosa's dashboard (the notch's are off in rosa mode).
    RosaBridge {
        integration: integration
    }
}
