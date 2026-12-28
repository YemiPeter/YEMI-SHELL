// From Quickintosh (GPL-3.0-or-later), ui/topbar/menubar/applemenu/AboutWindow.qml @ assembled; see qi/NOTICE.
import qs.qi.startup as Startup
import QtQuick
import Quickshell
import Quickshell.Io
import qs.qi.components
import qs.qi.services

Scope {
    id: root
    property bool opened: false
    signal closeRequested()
    readonly property int winWidth: 340
    readonly property int winHeight: 420

    Loader {
        active: root.opened
        sourceComponent: FloatingWindow {
    Binding on visible { when: Startup.Gate.pending; value: false }

            id: window
            title: I18n.tr('About Quickintosh')
            visible: root.opened
            implicitWidth: root.winWidth
            implicitHeight: root.winHeight
            minimumSize: Qt.size(root.winWidth, root.winHeight)
            maximumSize: minimumSize
            color: 'transparent'
            onClosed: root.closeRequested()

            AboutCard {
                hostWindow: window
                anchors.fill: parent
                logo: (Quickshell.shellDir + "/qi") + '/assets/branding/quickintosh.png'
                facts: [{label:I18n.tr('Processor'),value:cpu.result},
                        {label:I18n.tr('Graphics'),value:gpu.result},
                        {label:I18n.tr('Memory'),value:ram.result},
                        {label:I18n.tr('Kernel'),value:kernel.result}]
                onMoveRequested: window.startSystemMove()
                onCloseRequested: root.closeRequested()
                onMoreRequested: {SettingsLauncher.open('about');root.closeRequested()}
            }
            Process {
                id: cpu
                property string result: ''
                command: ['sh','-c',"awk -F ': ' '/model name/{print $2;exit}' /proc/cpuinfo"]
                running: true
                stdout: StdioCollector {onStreamFinished: cpu.result = text.trim()}
            }
            Process {
                id: gpu
                property string result: ''
                command: ['sh','-c',"lspci 2>/dev/null | grep -i 'vga\\|3d\\|display' | head -1 | sed 's/.*: //' | sed 's/ (rev [0-9a-f]*//' "]
                running: true
                stdout: StdioCollector {onStreamFinished: gpu.result = text.trim()}
            }
            Process {
                id: ram
                property string result: ''
                command: ['sh','-c',"free -h | awk '/^Mem:/{print $2}'"]
                running: true
                stdout: StdioCollector {onStreamFinished: ram.result = text.trim()}
            }
            Process {
                id: kernel
                property string result: ''
                command: ['uname','-r']
                running: true
                stdout: StdioCollector {onStreamFinished: kernel.result = text.trim()}
            }
        }
    }
}
