// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/TopBarPage.qml @ assembled; see qi/NOTICE.
import "../../../components/logo/LogoCatalog.js" as LogoCatalog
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
        title: I18n.tr("Éléments affichés")

        ConfigSwitch {
            text: I18n.tr("Bluetooth")
            checked: ShellConfig.options.topbar.showBluetooth
            onToggled: function(v) { ShellConfig.options.topbar.showBluetooth = v }
        }

        ConfigSwitch {
            text: I18n.tr("Wi-Fi")
            checked: ShellConfig.options.topbar.showWifi
            onToggled: function(v) { ShellConfig.options.topbar.showWifi = v }
        }

        ConfigSwitch {
            objectName: "menubar-ethernet-visibility"
            text: "Ethernet"
            checked: ShellConfig.options.topbar.showEthernet
            onToggled: value => ShellConfig.options.topbar.showEthernet = value
        }

        ConfigSwitch {
            objectName: "menubar-volume-visibility"
            text: I18n.tr("Show Sound in Menu Bar")
            checked: ShellConfig.options.topbar.volumeVisible
            onToggled: value => ShellConfig.options.topbar.volumeVisible = value
        }

        ConfigSwitch {
            text: I18n.tr("Icônes système (tray)")
            checked: ShellConfig.options.topbar.showSystemTray
            onToggled: function(v) { ShellConfig.options.topbar.showSystemTray = v }
        }

        ConfigSwitch {
            objectName: "menubar-tray-reveal"
            text: I18n.tr("Show system tray icons only on arrow click")
            description: I18n.tr("Keep the arrow visible even with few icons.")
            enabled: ShellConfig.options.topbar.showSystemTray
            checked: ShellConfig.options.topbar.trayOnArrowOnly
            onToggled: value => ShellConfig.options.topbar.trayOnArrowOnly = value
        }

        ConfigSwitch {
            text: I18n.tr("Control Center")
            checked: ShellConfig.options.topbar.showControlCenter
            onToggled: function(v) { ShellConfig.options.topbar.showControlCenter = v }
        }

        // YEMI-Shell: no switch for the assistant button, it is gone from the bar

        ConfigSwitch {
            text: I18n.tr("Spotlight")
            checked: ShellConfig.options.topbar.showSpotlight
            onToggled: function(v) { ShellConfig.options.topbar.showSpotlight = v }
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

        ConfigSwitch {
            text: I18n.tr("Afficher le badge de notification")
            enabled: ShellConfig.options.topbar.clockVisible
            checked: ShellConfig.options.topbar.clockBadgeVisible
            onToggled: function(v) { ShellConfig.options.topbar.clockBadgeVisible = v }
        }
    }
    ContentSection {
        title: I18n.tr("Batterie")

        ConfigSwitch {
            text: I18n.tr("Afficher la batterie")
            checked: ShellConfig.options.topbar.batteryVisible
            onToggled: function(v) { ShellConfig.options.topbar.batteryVisible = v }
        }

        ConfigSwitch {
            text: I18n.tr("Afficher le texte")
            enabled: ShellConfig.options.topbar.batteryVisible
            checked: ShellConfig.options.topbar.batteryTextVisible
            onToggled: function(v) { ShellConfig.options.topbar.batteryTextVisible = v }
        }

        ConfigSwitch {
            text: I18n.tr("Afficher l'icône")
            enabled: ShellConfig.options.topbar.batteryVisible
            checked: ShellConfig.options.topbar.batteryIconVisible
            onToggled: function(v) { ShellConfig.options.topbar.batteryIconVisible = v }
        }
    }






    ContentSection{title:I18n.tr("Menu bar background")
        ConfigSwitch{text:I18n.tr("Show background");checked:ShellConfig.options.topbar.backgroundEnabled;onToggled:value=>ShellConfig.options.topbar.backgroundEnabled=value}
        ColorSetting{visible:ShellConfig.options.topbar.backgroundEnabled;label:I18n.tr("Background color");value:ShellConfig.options.topbar.backgroundColor;onPicked:value=>ShellConfig.options.topbar.backgroundColor=String(value)}
        ConfigSlider{visible:ShellConfig.options.topbar.backgroundEnabled;text:I18n.tr("Color opacity");from:0;to:1;decimals:2;value:ShellConfig.options.topbar.backgroundOpacity;onMoved:value=>ShellConfig.options.topbar.backgroundOpacity=value}
        ConfigSwitch{visible:ShellConfig.options.topbar.backgroundEnabled || ShellConfig.options.topbar.blurEnabled;text:I18n.tr("Round outside corners");checked:ShellConfig.options.edges.roundMenuBackground;onToggled:value=>ShellConfig.options.edges.roundMenuBackground=value}
        ConfigSlider{visible:(ShellConfig.options.topbar.backgroundEnabled || ShellConfig.options.topbar.blurEnabled) && ShellConfig.options.edges.roundMenuBackground;text:I18n.tr("Corner radius");from:0;to:24;decimals:0;value:ShellConfig.options.edges.menuCornerRadius;onMoved:value=>ShellConfig.options.edges.menuCornerRadius=Math.round(value)}

        ConfigSwitch{text:I18n.tr("Blur background");checked:ShellConfig.options.topbar.blurEnabled;onToggled:value=>{ShellConfig.options.topbar.blurEnabled=value;SettingsPreferences.input('native-glass:menubar:enabled',value);if(value && SettingsPreferences.inputOverrides['native-glass:menubar:preset']===undefined)SettingsPreferences.input('native-glass:menubar:preset','subtle')}}
        ConfigSlider{visible:ShellConfig.options.topbar.blurEnabled;text:I18n.tr("Blur strength");from:0;to:8;decimals:2;value:SettingsPreferences.inputOverrides['native-glass:menubar:blur_strength'] ?? 1;onMoved:value=>SettingsPreferences.input('native-glass:menubar:blur_strength',value)}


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

    SettingsCard{title:I18n.tr("Menu bar logo")
        SettingsRow{label:I18n.tr("Show logo");kind:"switch";checked:ShellConfig.options.topbar.logoVisible;onToggled:value=>ShellConfig.options.topbar.logoVisible=value}
        SettingsRow{label:I18n.tr('Logo');kind:'button';buttonText:'Change…';onActivated:root.navigate('desktop')}
    }



    
}
