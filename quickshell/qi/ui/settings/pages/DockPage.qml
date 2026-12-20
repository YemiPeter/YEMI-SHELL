// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/DockPage.qml @ assembled; see qi/NOTICE.
import qs.qi.settingsapp
import Quickshell
import QtQuick
import qs.qi.tahoedock as Dock
import QtQuick.Layouts
import QtQuick.Controls
import qs.qi.services
import qs.qi.components
import qs.qi.ui.settings.widgets

ContentPage {
    id: root
    signal navigate(string page)
    DockSettingsPreview{}
    ContentSection {
        id: desktopOptions
        title: I18n.tr("Windows & Apps")
        readonly property var prefs: SettingsPreferences.stageManager
        readonly property string http: "x-scheme-handler/http"
        readonly property var browsers: (SettingsState.data.apps?.apps || []).filter(a => a.browser)
        readonly property int browserIndex: browsers.findIndex(a => a.id === SettingsState.data.apps?.defaults?.[http])
        function refresh() { if (visible && SettingsState.ready) SettingsState.query("apps", true) }
        Component.onCompleted: refresh()
        onVisibleChanged: refresh()
        Connections {
            target: SettingsState
            function onReadyChanged() { desktopOptions.refresh() }
            function onCompleted(name, result) {
                if (name !== "default-app") return
                const next = Object.assign({}, SettingsPreferences.defaultApps)
                next[result.mime] = result.app
                SettingsPreferences.defaultApps = next
                desktopOptions.refresh()
            }
            function onFailed(name, message) { if (name === "default-app") desktopOptions.refresh() }
        }
        Connections {
            target: DesktopEntries
            ignoreUnknownSignals: true
            function onApplicationsChanged() { desktopOptions.refresh() }
        }
        RowLayout {
            Layout.fillWidth: true
            ConfigSwitch {
                text: "Stage Manager"
                checked: desktopOptions.prefs.enabled
                onToggled: v => desktopOptions.prefs.enabled = v
            }
            TahoeButton {
                objectName: "customize-stage"
                property bool dialogVisible: customize.visible
                text: I18n.tr("Customize…")
                onClicked: customize.present()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            CFText { text: I18n.tr("Default web browser"); Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: 13 }
            TahoeCombo {
                Layout.maximumWidth: 230
                iconSources: desktopOptions.browsers.map(browser => {
                    const custom = Dock.DockIcons.overrideFor(browser.id)
                    if (custom || browser.iconPng) return custom || browser.iconPng
                    const path = Dock.DockIcons.forApp(browser)
                    return /\.png$/i.test(path) ? path : ""
                })
                objectName: "desktop-browser"
                model: desktopOptions.browsers.map(a => a.name)
                currentIndex: desktopOptions.browserIndex
                displayText: currentIndex >= 0 ? currentText : I18n.tr("None")
                enabled: count > 0 && !SettingsState.changing
                onActivated: i => {
                    const browser = desktopOptions.browsers[i]
                    if (browser) SettingsState.change("default-app", {mime: desktopOptions.http, app: browser.id})
                }
            }
        }
        StageManagerDialog {
            id: customize
            owner: desktopOptions
        }
    }
    ContentSection{title:I18n.tr("Dock")
SettingsFormRow {
            Layout.fillWidth:true
            Text {font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr("Position on screen");color:Theme.textPrimary;Layout.fillWidth:true}
            TahoeCombo {model:['Bottom','Left','Right'];currentIndex:['bottom','left','right'].indexOf(ShellConfig.options.dockAppearance.position);onActivated:i=>ShellConfig.options.dockAppearance.position=['bottom','left','right'][i]}
        }
ConfigSwitch {
            text: I18n.tr("Show Dock")
            checked: ShellConfig.options.dockAppearance.enable
            onToggled: function(v) { ShellConfig.options.dockAppearance.enable = v }
        }
ConfigSwitch {
            text: I18n.tr("Show Dock pin button")
            checked: ShellConfig.options.dockAppearance.showPinButton
            onToggled: function(v) { ShellConfig.options.dockAppearance.showPinButton = v }
        }
    }
    ContentSection{title:I18n.tr("Size & Magnification")
ConfigSlider {
            text: I18n.tr("Taille")
            value: ShellConfig.options.dockAppearance.iconSize
            from: 32
            to: 84
            decimals: 0
            valueSuffix: " px"
            onMoved: function(v) { ShellConfig.options.dockAppearance.iconSize = Math.round(v) }
        }
ConfigSwitch {
            text: I18n.tr("Grossissement à l'approche du curseur")
            checked: ShellConfig.options.dockAppearance.magnificationEnabled
            onToggled: function(v) { ShellConfig.options.dockAppearance.magnificationEnabled = v }
        }
ConfigSlider {
            text: I18n.tr("Niveau de grossissement")
            visible: ShellConfig.options.dockAppearance.magnificationEnabled
            value: ShellConfig.options.dockAppearance.magnification
            from: 1.0
            to: 2.0
            decimals: 2
            onMoved: function(v) { ShellConfig.options.dockAppearance.magnification = v }
        }
    }


        ContentSection{title:I18n.tr("Behavior")
ConfigSwitch {text:I18n.tr("Show recent applications");checked:ShellConfig.options.dockAppearance.showRecentApps;onToggled:v=>ShellConfig.options.dockAppearance.showRecentApps=v}
ConfigSwitch {text:I18n.tr("Minimize windows into application icon");checked:ShellConfig.options.dockAppearance.minimizeToAppIcon;onToggled:v=>ShellConfig.options.dockAppearance.minimizeToAppIcon=v}
ConfigSwitch {text:I18n.tr("Animate opening applications");checked:ShellConfig.options.dockAppearance.animateOpening;onToggled:v=>ShellConfig.options.dockAppearance.animateOpening=v}
ConfigSwitch {text:I18n.tr("Show indicators for open applications");checked:ShellConfig.options.dockAppearance.showIndicators;onToggled:v=>ShellConfig.options.dockAppearance.showIndicators=v}
ConfigSlider {text:I18n.tr("Auto-hide delay");from:0;to:1500;decimals:0;valueSuffix:" ms";value:ShellConfig.options.dockAppearance.hideDelay;onMoved:v=>ShellConfig.options.dockAppearance.hideDelay=Math.round(v)}
ConfigSwitch {
            text: I18n.tr("Masquer et afficher automatiquement le Dock")
            checked: ShellConfig.options.dockAppearance.hoverToReveal
            onToggled: function(v) { ShellConfig.options.dockAppearance.hoverToReveal = v }
        }
    }
    ContentSection{title:I18n.tr("Folders & Trash")
ConfigSwitch {text:I18n.tr("Show Trash");checked:ShellConfig.options.dockAppearance.showTrash;onToggled:v=>ShellConfig.options.dockAppearance.showTrash=v}
ConfigSwitch {text:I18n.tr("Ask before emptying Trash");checked:ShellConfig.options.dockAppearance.confirmEmptyTrash;onToggled:v=>ShellConfig.options.dockAppearance.confirmEmptyTrash=v}
ConfigSwitch {text:I18n.tr("Show Downloads stack");checked:ShellConfig.options.dockAppearance.showDownloads;onToggled:v=>ShellConfig.options.dockAppearance.showDownloads=v}
SettingsFormRow {
            Layout.fillWidth:true
            Text {font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr("Display folders as");color:Theme.textPrimary;Layout.fillWidth:true}
            TahoeCombo {model:['Stack of files','Folder'];currentIndex:ShellConfig.options.dockAppearance.stackDisplay==='folder' ? 1 : 0;onActivated:i=>ShellConfig.options.dockAppearance.stackDisplay=i===1 ? 'folder' : 'stack'}
        }
ConfigSwitch {text:I18n.tr("Show Recent Files stack");checked:ShellConfig.options.dockAppearance.showRecentFiles;onToggled:v=>ShellConfig.options.dockAppearance.showRecentFiles=v}
SettingsFormRow {
            Layout.fillWidth:true
            Text {font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr("View stack contents as");color:Theme.textPrimary;Layout.fillWidth:true}
            TahoeCombo {model:['Automatic','Fan','Grid','List'];currentIndex:['automatic','fan','grid','list'].indexOf(ShellConfig.options.dockAppearance.stackView);onActivated:i=>ShellConfig.options.dockAppearance.stackView=['automatic','fan','grid','list'][i]}
        }
SettingsFormRow {
            Layout.fillWidth:true
            Text {font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr("Sort folders by");color:Theme.textPrimary;Layout.fillWidth:true}
            TahoeCombo {model:['Date modified','Date added','Date created','Name','Kind','Size'];currentIndex:['modified','added','created','name','kind','size'].indexOf(ShellConfig.options.dockAppearance.stackSort);onActivated:i=>ShellConfig.options.dockAppearance.stackSort=['modified','added','created','name','kind','size'][i]}
        }
    }
    ContentSection{title:I18n.tr("Recent Applications")
ConfigSlider {text:I18n.tr("Recent application count");from:1;to:6;decimals:0;value:ShellConfig.options.dockAppearance.recentAppCount;onMoved:v=>ShellConfig.options.dockAppearance.recentAppCount=Math.round(v)}
    }
    ContentSection{title:I18n.tr("Apps excluded from Recents")

Text {font.family:'SF Pro Text';Layout.fillWidth:true;visible:ShellConfig.options.dockAppearance.recentAppBlacklist.length===0;text:I18n.tr("No excluded apps.");color:Theme.textSecondary;wrapMode:Text.WordWrap;font.pixelSize:12}
Repeater {
            model:ShellConfig.options.dockAppearance.recentAppBlacklist
            RowLayout {
                required property var modelData
                Layout.minimumHeight:48
                Layout.fillWidth:true
                Text {font.pixelSize:13;font.family:'SF Pro Text';Layout.fillWidth:true;text:parent.modelData.name || parent.modelData.key || String(parent.modelData);color:Theme.textPrimary;elide:Text.ElideRight}
                TahoeButton {text:I18n.tr("Allow again");onClicked:{const key=parent.modelData.key || parent.modelData;ShellConfig.options.dockAppearance.recentAppBlacklist=ShellConfig.options.dockAppearance.recentAppBlacklist.filter(app=>(app.key || app)!==key)}}
            }
        }
    }
    ContentSection{title:I18n.tr("Icon Treatment")
ConfigSlider {
            text: I18n.tr("Échelle du Dock")
            value: ShellConfig.options.dockAppearance.iconScale
            from: 0.8
            to: 1.6
            decimals: 2
            onMoved: function(v) { ShellConfig.options.dockAppearance.iconScale = v }
        }
ConfigSlider {
            text: I18n.tr("Débordement des icônes")
            value: ShellConfig.options.dockAppearance.iconOverflow
            from: -4
            to: 14
            decimals: 0
            valueSuffix: " px"
            onMoved: function(v) { ShellConfig.options.dockAppearance.iconOverflow = Math.round(v) }
        }
ConfigSwitch {
            text: I18n.tr("Teinter les icônes")
            checked: ShellConfig.options.dockAppearance.iconTint
            onToggled: function(v) { ShellConfig.options.dockAppearance.iconTint = v }
        }
Flow {
            Layout.fillWidth: true
            spacing: 10
            visible: ShellConfig.options.dockAppearance.iconTint

            Repeater {
                model: ["#0a84ff", "#bf5af2", "#ff375f", "#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#40c8e0", "#8e8e93", "#ffffff", "#1c1c1e"]

                delegate: Rectangle {
                    id: _swatch
                    required property string modelData
                    width: 26
                    height: 26
                    radius: 13
                    color: _swatch.modelData
                    border.width: ShellConfig.options.dockAppearance.iconTintColor === _swatch.modelData ? 3 : 1
                    border.color: ShellConfig.options.dockAppearance.iconTintColor === _swatch.modelData ? Theme.accent : "#33ffffff"

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellConfig.options.dockAppearance.iconTintColor = _swatch.modelData
                    }
                }
            }
        }
ConfigSlider {
            text: I18n.tr("Intensité de la teinte")
            visible: ShellConfig.options.dockAppearance.iconTint
            value: ShellConfig.options.dockAppearance.iconTintStrength
            from: 0.2
            to: 1.0
            decimals: 2
            onMoved: function(v) { ShellConfig.options.dockAppearance.iconTintStrength = v }
        }
ConfigSwitch {
            text: I18n.tr("Icônes monochromes")
            checked: ShellConfig.options.dockAppearance.monochromeIcons
            onToggled: function(v) { ShellConfig.options.dockAppearance.monochromeIcons = v }
        }
    }
    ContentSection {
        title:I18n.tr("Desktop")
        ConfigSlider{text:I18n.tr("Icon size");from:32;to:128;decimals:0;value:WidgetState.iconSize;onMoved:v=>WidgetState.resizeDesktopIcons(v)}
        ConfigSlider{text:I18n.tr("Grid spacing");from:16;to:96;decimals:0;value:WidgetState.iconSpacing;onMoved:v=>WidgetState.iconSpacing=Math.round(v)}
    }
    LogoSettings{}
    SettingsCard{title:I18n.tr("Widgets")
   SettingsRow{label:I18n.tr("Desktop Widgets");kind:'navigate';onActivated:root.navigate('widgets');separator:false}
  }

    

    

    HotCornersSettings{Layout.topMargin:0;Layout.bottomMargin:0}
}
