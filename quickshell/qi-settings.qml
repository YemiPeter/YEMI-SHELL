//@ pragma AppId org.yemishell.Settings
// Quickintosh's Settings app (quickshell/qi/settingsapp/SettingsWindow.qml) as its own Quickshell
// instance, so a failing page never touches the running shell. Started by
//   qs ipc call settings open [page]      (or: quickshell -p ~/.config/quickshell/qi-settings.qml)
// It quits five seconds after its window closes. See docs/QUICKINTOSH-IMPORT.md, phase 4.
import Quickshell
// Quickshell only registers a qs.* folder as a module when the root file imports it; pages are
// loaded later by a Loader. Same list as shell.qml (tests/test_qi_safety.py checks both).
import qs.qi.components as QiModule0
import qs.qi.components.glass as QiModule1
import qs.qi.rosa.services as QiModule2
import qs.qi.services as QiModule3
import qs.qi.settingsapp as QiModule4
import qs.qi.startup as QiModule5
import qs.qi.ui.settings.widgets as QiModule6
import qs.qi.ui.topbar.notch as QiModule7
import qs.qi.ui.topbar.notch.activities as QiModule8
import qs.qi.ui.topbar.notch.dashboard as QiModule9
import qs.qi.ui.topbar.statusarea.notifcenter as QiModule10
import qs.qi.yemi as QiModule11
import qs.qi.settingsapp as QiSettings

ShellRoot {
    QiSettings.SettingsWindow {}
}
