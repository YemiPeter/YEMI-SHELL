// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/WidgetsPage.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.qi.components
import qs.qi.services
import qs.qi.settingsapp
import qs.qi.ui.settings.widgets
ContentPage {
 id: root
    signal navigate(string page)
 Component.onCompleted:{if(String(WidgetState.dimWidgets)==='true')WidgetState.dimWidgets='auto';else if(String(WidgetState.dimWidgets)==='false')WidgetState.dimWidgets='never'}
 SettingsCard{title:I18n.tr('Desktop Widgets')
  SettingsRow{label:I18n.tr('Show Widgets');kind:'switch';checked:WidgetState.showDesktopWidgets;onToggled:value=>WidgetState.showDesktopWidgets=value}
  SettingsRow{label:I18n.tr('Appearance');kind:'navigate';value:I18n.tr('Icons & Widgets');onActivated:root.navigate('appearance')}
  SettingsRow{label:I18n.tr('Surface');kind:'choice';choices:['Liquid Glass','Solid','Transparent'];selection:['glass','solid','transparent'].indexOf(WidgetState.widgetMaterial);onPicked:index=>WidgetState.widgetMaterial=['glass','solid','transparent'][index]}
  SettingsRow{label:I18n.tr('Dim Widgets');kind:'choice';choices:['Automatically','Always','Never'];selection:Math.max(0,['auto','always','never'].indexOf(WidgetState.dimWidgets));onPicked:index=>WidgetState.dimWidgets=['auto','always','never'][index]}
  SettingsRow{label:I18n.tr('Free Placement with Control');kind:'switch';checked:WidgetState.allowCtrlFreePlacement;onToggled:value=>WidgetState.allowCtrlFreePlacement=value}
  SettingsRow{label:I18n.tr('Avoid Desktop Icons');kind:'switch';checked:WidgetState.avoidDesktopIcons;onToggled:value=>WidgetState.avoidDesktopIcons=value;separator:false}
 }
 SettingsCard{title:I18n.tr('Widget Gallery')
  SettingsRow{label:I18n.tr('Desktop Widgets');kind:'button';buttonText:I18n.tr('Edit Widgets…');onActivated:Quickshell.execDetached(['quickintosh','ipc','call','rice','widgetGallery','desktop'])}
  SettingsRow{label:I18n.tr('Notification Center');kind:'button';buttonText:I18n.tr('Edit Widgets…');onActivated:Quickshell.execDetached(['quickintosh','ipc','call','rice','widgetGallery','notifCenter']);separator:false}
 }
 SettingsCard{title:I18n.tr('Personalization')
  SettingsRow{label:I18n.tr('Weather');kind:'navigate';onActivated:root.navigate('weather');separator:false}
 }
}
