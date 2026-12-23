// From Quickintosh (GPL-3.0-or-later), settingsapp/WeatherPage.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.qi.components
import qs.qi.services
import qs.qi.settingsapp
import qs.qi.ui.settings.widgets
import qs.qi.rosa.services as Rosa
import "../../singletons" as QsSingletons
ContentPage {
 id:root
 property bool revealed:false
 readonly property var host:QsWindow.window
 Connections{target:root.host;function onVisibleChanged(){if(!root.host.visible)root.revealed=false}}
 SettingsCard{title:I18n.tr('Location')
  RowLayout{Layout.fillWidth:true;implicitHeight:48
   Text{Layout.fillWidth:true;text:I18n.tr('Weather location');color:Theme.textPrimary;font.pixelSize:13}
   TahoeButton{text:root.revealed ? I18n.tr('Hide location'):I18n.tr('Edit location…');onClicked:root.revealed=!root.revealed}
  }
  // YEMI-Shell: weather place: the island's own setting; empty = from your internet connection
  TahoeField{visible:root.revealed;Layout.fillWidth:true;text:root.revealed ? String(QsSingletons.Flags.islandWeatherPlace || ''):'';placeholderText:I18n.tr('Automatic (from your internet connection), or a city');onEditingFinished:if(root.revealed){QsSingletons.Flags.islandWeatherPlace=text.trim();Rosa.Prefs.set('weatherPlace',text.trim())}}
 }
 SettingsCard{title:I18n.tr('Alerts')
  SettingsRow{label:I18n.tr('Weather alerts');kind:'switch';checked:Rosa.Prefs.weatherEnabled;separator:false;onToggled:value=>Rosa.Prefs.set('weatherEnabled',value)}
 }
}
