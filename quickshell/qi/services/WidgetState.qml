pragma Singleton
// YEMI-Shell bridge (temporary, not imported): the one WidgetState setting the
// appearance and icon services read before the desktop-widgets phase
// (docs/QUICKINTOSH-IMPORT.md, phase 5) brings the real service.
import QtQuick
import Quickshell

Singleton {
    property string widgetStyle: "auto"
}
