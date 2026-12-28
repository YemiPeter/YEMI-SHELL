# The old bar (Mac style)

Taken off the shell on 2026-12-28. The owner wants to build a bar of their own; the live bar is
`qi/yemi/bar/Bar.qml` (docs/BAR.md). Nothing here is loaded: it is kept just in case.

Every file keeps the path it had under `quickshell/`:

| What | Where |
|---|---|
| The whole bar | `qi/ui/topbar/TopBar.qml` |
| Left: logo, app name, app menus | `qi/ui/topbar/menubar/`, `qi/components/BarLogo.qml`, `qi/services/{NativeAppMenus,MenuActions,MenuCoordinator}.qml` and their two `.py` helpers |
| Logo menu and About window | `qi/ui/topbar/menubar/applemenu/` |
| Right side | `qi/ui/topbar/statusarea/StatusArea.qml` |
| App tray, Bluetooth devices, sharing light, stats | `statusarea/systemtray/`, `qi/ui/osd/BTBatteryPopup.qml`, `statusarea/ScreenSharingIndicator.qml`, `qi/island-shelf/ShelfStatsReadout.qml` |
| Volume, battery, Bluetooth, Wi-Fi, wired: icons and menus | `statusarea/{volume,battery,bluetooth,wifi}/`, `statusarea/controlcenter/panels/`, `statusarea/StatusSubMenuWindow.qml` |
| Quick controls (one button, four controls) | `qi/yemi/barquick/`, with its tests in `tests/` |
| The strip behind the whole bar (colour, blur, round corners) | `qi/components/MenuBarBackground.qml`, `qi/tools/menu-corners.py`; its options were `topbar.background...`, `topbar.blurEnabled`, `edges.roundMenuBackground` |
| Logo settings | `qi/ui/settings/pages/LogoSettings.qml` |
| Its Settings page, as cut down; Settings → Menu Bar is `qi/yemi/settingspages/BarPage.qml` now | `qi/ui/settings/pages/TopBarPage.qml` |
| `trimmed/` | whole copies of the two files that were only cut down: the desktop root and the Menu Bar settings page |

To bring one piece back: `git mv` it to its old path (do not leave a copy here), use it from `Bar.qml`, copy its lines
from `trimmed/`, then run `python3 qi/tools/qi-register.py`. Its options (`topbar.show...`) were removed from
`qi/services/ShellConfig.qml`. The complete old bar, working, is commit `79cfb90`. Icon pictures stayed in `qi/assets`.
