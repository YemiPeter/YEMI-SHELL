// From Quickintosh (GPL-3.0-or-later), components/CornerSettings.qml @ assembled; see qi/NOTICE.
import QtQuick
import QtQuick.Layouts
import qs.qi.services
import qs.qi.components
import qs.qi.settingsapp
import qs.qi.ui.settings.widgets
SettingsCard{
 title:I18n.tr('Screen Corners')
 readonly property var cfg:ShellConfig.options.edges
 SettingsRow{label:I18n.tr('Rounded screen corners');kind:'switch';checked:cfg.roundedCorners;onToggled:value=>cfg.roundedCorners=value}
 ConfigSlider{visible:cfg.roundedCorners;text:I18n.tr('Radius');from:0;to:80;decimals:0;value:cfg.cornerRadius;onMoved:value=>cfg.cornerRadius=Math.round(value)}
 SettingsRow{label:I18n.tr('Hide corners in full screen');kind:'switch';checked:cfg.hideCornersFullscreen;separator:false;onToggled:value=>cfg.hideCornersFullscreen=value}
}
