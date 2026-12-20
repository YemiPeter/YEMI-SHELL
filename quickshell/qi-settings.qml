//@ pragma AppId org.yemishell.Settings
// Quickintosh's Settings app (quickshell/qi/settingsapp/SettingsWindow.qml) as its own Quickshell
// instance, so a failing page never touches the running shell. Started by
//   qs ipc call settings open [page]      (or: quickshell -p ~/.config/quickshell/qi-settings.qml)
// It quits five seconds after its window closes. See docs/QUICKINTOSH-IMPORT.md, phase 4.
import Quickshell
// Quickshell only registers a qs.* folder as a module when the root file imports it; pages are
// loaded later by a Loader. Same list as shell.qml (tests/test_qi_safety.py checks both).
import qs.qi.capture as QiModule0
import qs.qi.components as QiModule1
import qs.qi.components.glass as QiModule2
import qs.qi.file_drag as QiModule3
import qs.qi.quicklook as QiModule4
import qs.qi.rosa.overlays as QiModule5
import qs.qi.rosa.panels as QiModule6
import qs.qi.rosa.reusables as QiModule7
import qs.qi.rosa.services as QiModule8
import qs.qi.services as QiModule9
import qs.qi.settingsapp as QiModule10
import qs.qi.startup as QiModule11
import qs.qi.tahoedock as QiModule12
import qs.qi.ui.desktop as QiModule13
import qs.qi.ui.dock as QiModule14
import qs.qi.ui.lockscreen as QiModule15
import qs.qi.ui.osd as QiModule16
import qs.qi.ui.settings.pages as QiModule17
import qs.qi.ui.settings.widgets as QiModule18
import qs.qi.ui.switcher as QiModule19
import qs.qi.ui.topbar as QiModule20
import qs.qi.ui.topbar.menubar as QiModule21
import qs.qi.ui.topbar.menubar.activewindows as QiModule22
import qs.qi.ui.topbar.menubar.applemenu as QiModule23
import qs.qi.ui.topbar.menubar.globalmenu as QiModule24
import qs.qi.ui.topbar.menubar.globalmenu.data as QiModule25
import qs.qi.ui.topbar.notch as QiModule26
import qs.qi.ui.topbar.notch.activities as QiModule27
import qs.qi.ui.topbar.notch.dashboard as QiModule28
import qs.qi.ui.topbar.statusarea as QiModule29
import qs.qi.ui.topbar.statusarea.ai as QiModule30
import qs.qi.ui.topbar.statusarea.battery as QiModule31
import qs.qi.ui.topbar.statusarea.bluetooth as QiModule32
import qs.qi.ui.topbar.statusarea.clock as QiModule33
import qs.qi.ui.topbar.statusarea.controlcenter as QiModule34
import qs.qi.ui.topbar.statusarea.controlcenter.panels as QiModule35
import qs.qi.ui.topbar.statusarea.notifcenter as QiModule36
import qs.qi.ui.topbar.statusarea.spotlight as QiModule37
import qs.qi.ui.topbar.statusarea.systemtray as QiModule38
import qs.qi.ui.topbar.statusarea.volume as QiModule39
import qs.qi.ui.topbar.statusarea.wifi as QiModule40
import qs.qi.ui.widgets as QiModule41
import qs.qi.ui.widgets.types as QiModule42
import qs.qi.workspaceoverview as QiModule43
import qs.qi.yemi as QiModule44
import qs.qi.settingsapp as QiSettings

ShellRoot {
    QiSettings.SettingsWindow {}
}
