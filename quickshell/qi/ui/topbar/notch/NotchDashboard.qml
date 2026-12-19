// From Quickintosh (GPL-3.0-or-later), ui/topbar/notch/NotchDashboard.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import QtQuick.Layouts
import qs.qi.components
import qs.qi.ui.topbar.notch.dashboard

ColumnLayout {
    id: root
    property Component profileModule
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        NotchTabBar {
            id: tabBar
            Layout.fillWidth: true
        }

        AmbientBadges {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        }
    }

    PageLoader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        index: tabBar.currentIndex
        pages: [dashboardComp, performanceComp, yemiSettingsComp]
    }

    Component { id: dashboardComp;   DashboardPage { profileModule: root.profileModule } }
    Component { id: performanceComp; PerformancePage {} }
    // YEMI-Shell: settings tab (the island settings page, modules/island/components/tabs/SettingsTab.qml)
    Component { id: yemiSettingsComp; Loader { objectName: "yemiSettingsTab"; source: Qt.resolvedUrl("../../../../modules/island/components/tabs/SettingsTab.qml") } }
}
