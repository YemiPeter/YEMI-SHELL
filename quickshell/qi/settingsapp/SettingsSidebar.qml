pragma ComponentBehavior: Bound
// From Quickintosh (GPL-3.0-or-later), settingsapp/SettingsSidebar.qml @ assembled; see qi/NOTICE.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs.qi.services
import "../../singletons" as QsSingletons

ListView {
    id: list
    required property string route
    required property string query
    signal chosen(var result)
    function activateCurrent() {
        if (currentIndex >= 0 && currentIndex < count) chosen(model[currentIndex])
    }
    clip: true
    spacing: 1
    cacheBuffer: 100
    reuseItems: true
    activeFocusOnTab: true
    model: query ? SettingsCatalog.search(query) : SettingsCatalog.sidebar
    onModelChanged: {
        currentIndex = query ? 0 : model.findIndex(p => p.id === SettingsCatalog.parentPage(route))
        if (query) positionViewAtBeginning()
    }
    header: Item { // YEMI-Shell: the name of the first section, the bar and the island
        width: list.width; height: section.visible ? 26 : 0
        Text {
            id: section
            objectName: 'firstSection'
            text: list.query ? '' : SettingsCatalog.firstSection
            visible: !!text
            x: 8; anchors.verticalCenter: parent.verticalCenter
            color: QsSingletons.Look.textDim
            font.family: QsSingletons.Look.font; font.pixelSize: QsSingletons.Look.size.sm
        }
    }
    Keys.onReturnPressed: activateCurrent()
    Keys.onEnterPressed: activateCurrent()
    Item {
        id: sidebarScrollHost
        parent: list
        anchors.fill: parent
        z: 20
    }
    ScrollBar.vertical: SettingsScrollBar {
        sidebar: true
        parent: sidebarScrollHost
        x: list.width - width
        y: 16
        height: Math.max(0, list.height - 32)
    }
    Text {
        anchors.centerIn: parent
        visible: list.count === 0 && !!list.query
        width: parent.width - 12
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        text: I18n.tr("No settings found")
        color: Theme.textSecondary
        font.pixelSize: 13
    }
    delegate: AbstractButton {
        id: entry
        required property var modelData
        required property int index
        readonly property bool profile: modelData.id === 'account' && !list.query
        readonly property bool child: !!modelData.term
        readonly property bool selected: list.query ? ListView.isCurrentItem : SettingsCatalog.parentPage(list.route) === modelData.id
        readonly property color ink: QsSingletons.Look.text /* YEMI-Shell: look A */
        width: Math.max(0, list.width - 14)
        height: topPadding + Math.max(profile ? 50 : child ? 26 : 31, contentItem.implicitHeight + 6)
        padding: 0
        topPadding: index > 0 && list.model[index-1]?.group !== modelData.group ? 9 : 0
        leftPadding: child ? 34 : 6
        rightPadding: 5
        focusPolicy: Qt.NoFocus
        Accessible.name: caption.text
        hoverEnabled: true
        onClicked: list.chosen(modelData)
        background: Rectangle {
            y: entry.topPadding
            height: entry.height - y
            width: entry.width
            radius: 8
            color: entry.selected ? QsSingletons.Look.accentSoft : entry.down ? QsSingletons.Look.pillHover : entry.hovered ? QsSingletons.Look.pill : 'transparent'
            Behavior on color {
                enabled: !SettingsPreferences.accessibility.reduceMotion && !entry.selected
                ColorAnimation { duration: entry.down ? 80 : entry.hovered ? 120 : 150; easing.type: Easing.OutCubic }
            }
            border.width: list.activeFocus && entry.ListView.isCurrentItem ? 2 : 0
            border.color: entry.selected ? 'white' : Theme.accent
        }
        contentItem: RowLayout {
            spacing: 7
            Item {
                visible: !entry.child
                Layout.preferredWidth: entry.profile ? 36 : AppearanceState.sidebarIconSize
                Layout.preferredHeight: width
                SettingsSidebarIcon {
                    objectName: 'settings-sidebar-icon-' + entry.modelData.id
                    visible: !entry.profile
                    anchors.fill: parent
                    source: (Quickshell.shellDir + "/qi")+'/assets/icons/settings/'+entry.modelData.icon
                }
                Loader {
                    anchors.fill: parent
                    active: entry.profile
                    sourceComponent: AccountAvatar {}
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    id: caption
                    Layout.fillWidth: true
                    text: entry.profile ? ProfileState.displayName || I18n.tr('Your Account') : entry.child ? I18n.tr(entry.modelData.term) : entry.modelData.title
                    font.family: 'SF Pro Text'
                    font.pixelSize: entry.child ? 12 : AppearanceState.sidebarFontSize
                    font.weight: entry.profile || (list.query && !entry.child) ? Font.DemiBold : Font.Normal
                    color: entry.ink
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 11
                    SettingsTip { visible: caption.truncated && entry.hovered; text: caption.text }
                }
                Text {
                    visible: entry.profile
                    text: I18n.tr('Local Account')
                    font.pixelSize: 11
                    color: entry.selected ? entry.ink : Theme.textSecondary
                }
            }
        }
    }
}
