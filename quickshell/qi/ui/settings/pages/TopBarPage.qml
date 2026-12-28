// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/TopBarPage.qml @ assembled; see qi/NOTICE.
import qs.qi.settingsapp
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.qi.rosa.services as Rosa
import QtQuick.Layouts
import qs.qi.services
import qs.qi.components
import qs.qi.ui.settings.widgets
import "../../../yemi/settingspages" as YemiCards

ContentPage {
    id: root
    signal navigate(string page)
    // YEMI-Shell: the bar's buttons, a row each
    YemiCards.BarButtonsCard { Layout.fillWidth: true; onOpenPage: page => root.navigate(page) }
    SettingsCard {
        SettingsRow {
            label: I18n.tr("Automatically hide and show the menu bar")
            kind: "choice"
            choices: [I18n.tr("Always"), I18n.tr("On Desktop Only"), I18n.tr("In Full Screen Only"), I18n.tr("Never")]
            selection: MenuBarMetrics.hideModes.indexOf(MenuBarMetrics.hideMode)
            onPicked: index => {
                const mode = MenuBarMetrics.hideModes[index]
                if (!mode) return
                ShellConfig.options.menuBar.hideMode = mode
                ShellConfig.options.menuBar.autoHide = mode === 'always' || mode === 'desktop'
            }
        }
    }
    ContentSection {
        title: I18n.tr("Horloge")

        ConfigSwitch {
            text: I18n.tr("Afficher l'horloge")
            checked: ShellConfig.options.topbar.clockVisible
            onToggled: function(v) { ShellConfig.options.topbar.clockVisible = v }
        }

        ConfigSwitch {
            text: I18n.tr("Afficher la date")
            enabled: ShellConfig.options.topbar.clockVisible
            checked: ShellConfig.options.topbar.clockTextVisible
            onToggled: function(v) { ShellConfig.options.topbar.clockTextVisible = v }
        }
    }






    ContentSection {
        title: I18n.tr("Menu bar colors")
        SettingsFormRow {
            CFText {font.pixelSize:13;font.family:'SF Pro Text'; text:I18n.tr("Text and icons");color:Theme.textPrimary;Layout.fillWidth:true }
            TahoeCombo {
                model:["Automatic contrast","Light foreground","Dark foreground","Custom color"]
                currentIndex:["auto","light","dark","custom"].indexOf(ShellConfig.options.topbar.foregroundMode)
                onActivated:i=>ShellConfig.options.topbar.foregroundMode=["auto","light","dark","custom"][i]
            }
        }
        ColorSetting{visible:ShellConfig.options.topbar.foregroundMode==="custom";label:I18n.tr("Text and icons");value:ShellConfig.options.topbar.foregroundColor;onPicked:value=>ShellConfig.options.topbar.foregroundColor=String(value)}
        
    }




    
}
