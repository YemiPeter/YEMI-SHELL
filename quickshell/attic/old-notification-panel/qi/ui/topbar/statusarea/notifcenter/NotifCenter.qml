// From Quickintosh (GPL-3.0-or-later), ui/topbar/statusarea/notifcenter/NotifCenter.qml @ assembled; see qi/NOTICE.
import qs.qi.startup as Startup
import qs.qi.services as RenderPolicy
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.qi.components.glass
import qs.qi.components
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter

Scope {
    id: root

    property bool opened: false
    property bool warmed: false
    Timer { interval: 1100; running: true; onTriggered: root.warmed = true }
    property var  notifServer: null
    signal closing()

    onOpenedChanged: {
        NotifService.centerOpened = root.opened
    }
    Connections{target:NotifService;function onNotificationActivated(){if(root.opened)root.closing()}}

    readonly property var displayScreen:Quickshell.screens.find(s=>s.name===Hyprland.focusedMonitor?.name) || Quickshell.screens[0]
    readonly property int panelWidth:   Math.min(344,(root.displayScreen?.width || 1920)-32)
    readonly property int panelMarginR: 16
    readonly property int topOffset: MenuBarMetrics.panelTop

    Presence {
        id: presence
        wanted: root.opened
        exitDuration: ShellMotion.exit(.6)
    }

    Loader {
        active: !Startup.Gate.pending && (root.warmed || presence.present)
        asynchronous: !root.opened
        sourceComponent: Component {
            PanelWindow {
    Binding on visible { when: Startup.Gate.pending; value: false }

                id: ncWin
                Connections {
                    target: root
                    function onOpenedChanged() {
                        if (!root.opened) {
                            notificationScroll.cancelFlick()
                        }
                    }
                }
                visible: presence.present

                screen:root.displayScreen

                WlrLayershell.namespace:     "quickshell:notifcenter"
                WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                WlrLayershell.layer:         WlrLayer.Overlay
                color:         "transparent"
                exclusiveZone: -1
                anchors { top: true; right: true; bottom: true; left: true }

                mask: !root.opened ? emptyMask : menubarPassMask
                Region{id:menubarPassMask;x:0;y:32;width:ncWin.width;height:Math.max(0,ncWin.height-32)}
                Region { id: emptyMask }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.closing()
                }

                Item {
                    id: panel
                    readonly property bool themed: false
                visible: presence.present
                    width:  root.panelWidth
                    anchors.top:         parent.top
                    anchors.right:       parent.right
                    anchors.bottom:      parent.bottom
                    anchors.topMargin:   root.topOffset
                    anchors.rightMargin: root.panelMarginR

                    readonly property bool vis: root.opened

                    transform: Translate {
                        x: panel.vis ? 0 : root.panelWidth + root.panelMarginR
                        Behavior on x {
                            NumberAnimation {
                                duration: panel.vis ? ShellMotion.enter(.6):ShellMotion.exit(.55)
                                easing.type: panel.vis ? Easing.OutCubic:Easing.InOutCubic
                            }
                        }
                    }
                    opacity: panel.vis ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: panel.vis ? ShellMotion.enter(.6):ShellMotion.exit(.55); easing.type: Easing.BezierSpline; easing.bezierCurve: ShellMotion.effectsCurve }
                    }

                    Keys.onEscapePressed:root.closing()
                    focus:root.opened
                    MouseArea {
                        anchors.fill: parent
                        propagateComposedEvents: false
                        onPressed: panel.forceActiveFocus()
                        onClicked: function(e) { e.accepted = true }
                    }

                    Flickable {
                        id:notificationScroll
                        readonly property int gutter: 10
                        readonly property real cardWidth: width-gutter
                        anchors.leftMargin: -gutter
                        anchors.fill: parent
                        anchors.rightMargin:16
                        contentWidth:  width
                        contentHeight: _col.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical:ScrollBar{
                            objectName:"notification-widget-scrollbar"
                            parent:panel;x:panel.width-width;y:0;height:notificationScroll.height
                            policy:ScrollBar.AsNeeded
                            id:notificationBar;hoverEnabled:true;width:12;padding:0;minimumSize:0.08
                            contentItem:Item{implicitWidth:12
                                Rectangle{anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;width:notificationBar.hovered || notificationBar.pressed ? 8:5;height:parent.height;radius:width/2;color:Theme.ink(parent,true);opacity:notificationBar.active || notificationBar.hovered || notificationBar.pressed ? .55:0
                                    Behavior on width{NumberAnimation{duration:ShellMotion.effects(.6)}}
                                    Behavior on opacity{NumberAnimation{duration:ShellMotion.effects(.6)}}
                                }
                            }
                        }

                        ColumnLayout {
                            id: _col
                            x: notificationScroll.gutter
                            width: notificationScroll.cardWidth
                            spacing: 8

                            ColumnLayout {
                                id: _notifsBlock
                                Layout.fillWidth: true
                                spacing: 8

                                SequentialAnimation {
                                    id: _clearAnim
                                    NumberAnimation { target: _notifsBlock; property: "opacity"; to: 0; duration: ShellMotion.fade(); easing.type: Easing.BezierSpline; easing.bezierCurve: ShellMotion.effectsCurve }
                                    ScriptAction { script: NotifService.dismissAll() }
                                    PauseAnimation { duration: 20 }
                                    NumberAnimation { target: _notifsBlock; property: "opacity"; to: 1; duration:RenderPolicy.ShellMotion.duration(1) }
                                }

                                Repeater {
                                    model: NotifService.systemGroupModel
                                    delegate: NotifStack {
                                        viewportTop:notificationScroll.contentY-y
                                        viewportHeight:notificationScroll.height
                                        Layout.fillWidth: true
                                        Layout.topMargin: index === 0 ? 8 : 0
                                        required property string groupName
                                        required property int index
                                        appName:groupName
                                        items:(NotifService.systemGroupsList.find(group=>group.appName===groupName)?.items || [])
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin:   8
                                    Layout.leftMargin:  2
                                    Layout.rightMargin: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: I18n.tr("Notification Center")
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        font.family: "SF Pro Text"
                                        color: Theme.ink(parent, false)
                                        renderType: Text.NativeRendering
                                    }

                                    NotifControl {
                                        objectName: "notification-clear-all"
                                        closeIconOpacity: 1
                                        visible: NotifService.trackedCount > 0
                                        Accessible.name: I18n.tr("Clear All")
                                        onClicked: _clearAnim.start()
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 36
                                    visible: NotifService.trackedCount === 0

                                    Text {
                                        anchors.centerIn: parent
                                        text: I18n.tr("No Notifications")
                                        font.pixelSize: 12
                                        font.family: "SF Pro Text"
                                        color: Qt.rgba(1, 1, 1, 0.40)
                                        renderType: Text.NativeRendering
                                    }
                                }

                                Repeater {
                                    model: NotifService.appGroupModel
                                    delegate: NotifStack {
                                        viewportTop:notificationScroll.contentY-y
                                        viewportHeight:notificationScroll.height
                                        Layout.fillWidth: true
                                        required property string groupName
                                        required property int index
                                        appName:groupName
                                        items:(NotifService.appGroupsList.find(group=>group.appName===groupName)?.items || [])
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 10
                                    visible: NotifService.trackedCount > 0
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 10
                            }
                        }
                    }
                }

                GlassBackdrop { id: notificationBackdrop; element: "notifcenter"; gateEnabled:false;preload:true;hostWindow:ncWin;warmItem:panel;preparationRegion:Qt.rect(screenSize.width-root.panelWidth-root.panelMarginR,root.topOffset,root.panelWidth,screenSize.height-root.topOffset);presentationActive:presence.present }
            }
        }
    }
}
