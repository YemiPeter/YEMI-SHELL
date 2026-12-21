// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/RosaPage.qml @ assembled; see qi/NOTICE.
import qs.qi.settingsapp
import "../../../island-shelf"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.qi.services
import qs.qi.components
import qs.qi.ui.settings.widgets
import qs.qi.rosa.services as Rosa
import "../../../../singletons" as QsSingletons

ContentPage {
    id: root
    signal navigate(string page)
    pageTitle: "Dynamic Island"
    property bool weatherLocationRevealed:false
    // YEMI-Shell: island kind. Which island the island and Mac styles show (Flags.islandKind): the first island or rosa.
    ContentSection {
        title: I18n.tr("Island")
        RowLayout {
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: I18n.tr("Island"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiIslandKind"
                model: ["Island", "Rosa"]
                currentIndex: QsSingletons.Flags.islandKind === "rosa" ? 1 : 0
                onActivated: index => QsSingletons.Flags.islandKind = index === 1 ? "rosa" : "island"
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: I18n.tr("Desktop style"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiBarStyle"
                model: ["Pill", "Island", "Quickintosh"]
                currentIndex: Math.max(0, ["pill", "island", "quickintosh"].indexOf(QsSingletons.Flags.barStyle))
                onActivated: index => QsSingletons.Flags.barStyle = ["pill", "island", "quickintosh"][index]
            }
        }
    }
    ContentSection{title:I18n.tr("Shape & Material");ShelfAppearance{Layout.fillWidth:true;settingsPage:true;showAdvancedSections:false}}
    ContentSection {
        title:I18n.tr("Workspaces")
        ConfigSwitch {
            objectName:"island-workspace-setting"
            text:I18n.tr("Show workspace indicators")
            checked:Rosa.IslandConfig.s("workspaceIndicators")
            onToggled:value=>Rosa.IslandConfig.setStyle("workspaceIndicators",value)
        }
    }
    ContentSection{title:I18n.tr("Navigation & Favorites");NavigationSettings{Layout.fillWidth:true;settingsPage:true}}
    ContentSection{title:I18n.tr("Contextual Icons");IconSettings{Layout.fillWidth:true;settingsPage:true}}

    ContentSection {
        title:I18n.tr("Media color")
        SettingsFormRow {
            Layout.fillWidth:true
            Text{font.family:'SF Pro Text';Layout.fillWidth:true;text:I18n.tr("Color source");color:Theme.textPrimary;font.pixelSize:13}
            TahoeCombo{model:["Album artwork","System accent","Custom"];currentIndex:["album","system","custom"].indexOf(Rosa.IslandConfig.s("mediaColorMode"));onActivated:index=>Rosa.IslandConfig.setStyle("mediaColorMode",["album","system","custom"][index])}
        }
        ColorSetting{visible:Rosa.IslandConfig.s("mediaColorMode")==="custom";label:I18n.tr("Media color");value:Rosa.IslandConfig.s("mediaCustomColor");onPicked:value=>Rosa.IslandConfig.setStyle("mediaCustomColor",String(value))}
        ConfigSwitch{text:I18n.tr("Audio indicator gradient");checked:Rosa.IslandConfig.s("mediaGradient");onToggled:value=>Rosa.IslandConfig.setStyle("mediaGradient",value)}
        ConfigSwitch{visible:Rosa.IslandConfig.s("mediaGradient");text:I18n.tr("Custom gradient color");checked:Rosa.IslandConfig.s("mediaGradientCustom");onToggled:value=>Rosa.IslandConfig.setStyle("mediaGradientCustom",value)}
        ColorSetting{visible:Rosa.IslandConfig.s("mediaGradient") && Rosa.IslandConfig.s("mediaGradientCustom");label:I18n.tr("Gradient end color");value:Rosa.IslandConfig.s("mediaGradientEnd");onPicked:value=>Rosa.IslandConfig.setStyle("mediaGradientEnd",String(value))}
        ConfigSwitch{text:I18n.tr("Do Not Disturb while screen sharing");checked:SettingsPreferences.focus.autoDndSharing;onToggled:value=>SettingsPreferences.focus.autoDndSharing=value}
    }
    ContentSection {
        title: I18n.tr("Command Center")
        ConfigSwitch {
            text: I18n.tr("Show media player")
            checked: Rosa.IslandConfig.s("commandShowMedia")
            onToggled: value => Rosa.IslandConfig.setStyle("commandShowMedia", value)
        }
        ConfigSwitch {
            text: I18n.tr("Show clock and date")
            checked: Rosa.IslandConfig.s("commandShowClock")
            onToggled: value => Rosa.IslandConfig.setStyle("commandShowClock", value)
        }
    }
    ContentSection {
        title: I18n.tr("Dashboard")
        SettingsRow{objectName:"customize-shelf-navigation";iconIndex:-1;label:I18n.tr("Customize shelf");kind:"navigate";onActivated:Quickshell.execDetached(["quickintosh","ipc","call","shelf","open","8"])}
        Repeater {
            model: [
                {key:"dashboardEnabled", label:I18n.tr("Open dashboard with right click")},
                {key:"dashboardCamera", label:I18n.tr("Offer camera in profile tile")},
                {key:"dashboardWeatherLocation", label:I18n.tr("Show weather location")}
            ]
            delegate: ConfigSwitch {
                required property var modelData
                text: modelData.label
                checked: Rosa.IslandConfig.s(modelData.key)
                onToggled: function(value) { Rosa.IslandConfig.setStyle(modelData.key, value) }
            }
        }
    }

    // YEMI-Shell: idle animations. What the resting island does (Flags.idle*, qi/yemi/idle; rosa's own effects below).
    ContentSection {
        title: I18n.tr("Idle animations")
        ConfigSwitch {
            objectName: "yemiIdleLife"
            text: I18n.tr("Animate the island at rest")
            checked: QsSingletons.Flags.idleLife
            onToggled: value => QsSingletons.Flags.idleLife = value
        }
        RowLayout {
            Layout.fillWidth: true
            enabled: QsSingletons.Flags.idleLife
            Text { Layout.fillWidth: true; text: I18n.tr("Face"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiIdleFace"
                model: [I18n.tr("Time and date"), I18n.tr("Clock, eyes peek out"), I18n.tr("Clock"), I18n.tr("Eyes")]
                currentIndex: Math.max(0, ["datetime", "mix", "clock", "eyes"].indexOf(QsSingletons.Flags.idleFace))
                onActivated: index => QsSingletons.Flags.idleFace = ["datetime", "mix", "clock", "eyes"][index]
            }
        }
        RowLayout {
            Layout.fillWidth: true
            enabled: QsSingletons.Flags.idleLife
            Text { Layout.fillWidth: true; text: I18n.tr("Show the date"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiIdleDate"
                readonly property var values: [0, 1, 5, 15, 60]
                model: [I18n.tr("Never"), I18n.tr("Every minute"), I18n.tr("Every 5 minutes"), I18n.tr("Every 15 minutes"), I18n.tr("Every hour")]
                currentIndex: Math.max(0, values.indexOf(QsSingletons.Flags.idleDateEvery))
                onActivated: index => QsSingletons.Flags.idleDateEvery = values[index]
            }
        }
        Repeater {
            model: [
                { key: "idleClock24", label: I18n.tr("24-hour time") },
                { key: "idleGlance", label: I18n.tr("Weather and battery glances") },
                { key: "idleBreathe", label: I18n.tr("Breathing") },
                { key: "idleSweep", label: I18n.tr("Light sweep") },
                { key: "idleSleep", label: I18n.tr("Sleep after 3 minutes at rest") }
            ]
            delegate: ConfigSwitch {
                required property var modelData
                enabled: QsSingletons.Flags.idleLife
                text: modelData.label
                checked: QsSingletons.Flags[modelData.key]
                onToggled: value => QsSingletons.Flags[modelData.key] = value
            }
        }
        Repeater {
            model: [
                { key: "magnet", label: I18n.tr("Stretch toward the pointer") },
                { key: "comet", label: I18n.tr("Notification drop") },
                { key: "sparks", label: I18n.tr("Sparkles on new events") }
            ]
            delegate: ConfigSwitch {
                required property var modelData
                text: modelData.label
                checked: Rosa.IslandConfig.s(modelData.key)
                onToggled: function(value) { Rosa.IslandConfig.setStyle(modelData.key, value) }
            }
        }
    }

    readonly property var settingsHost:QsWindow.window
    Connections {
        target:root.settingsHost
        function onVisibleChanged(){if(!root.settingsHost.visible)root.weatherLocationRevealed=false}
    }
    ContentSection {
        title: I18n.tr("Dynamic Island")
        ConfigSwitch {
            text: I18n.tr("Use enhanced Dynamic Island")
            checked: ShellConfig.options.topbar.islandProvider === "rosa"
            onToggled: function(v) { ShellConfig.options.topbar.islandProvider = v ? "rosa" : "classic" }
        }
        ConfigSwitch {
            text: I18n.tr("Show the island")
            checked: ShellConfig.options.topbar.notchVisible && Rosa.IslandConfig.s("enabled")
            onToggled: function(v) { ShellConfig.options.topbar.notchVisible=v; Rosa.IslandConfig.setStyle("enabled",v) }
        }
        ConfigSwitch {
            text: I18n.tr("Island sound effects")
            checked: Rosa.Prefs.sfxEnabled
            onToggled: function(v) { Rosa.Prefs.set("sfxEnabled",v) }
        }
        ConfigSwitch {
            text: I18n.tr("Weather alerts")
            checked: Rosa.Prefs.weatherEnabled
            onToggled: function(v) { Rosa.Prefs.set("weatherEnabled",v) }
        }
        SettingsRow{objectName:"weather-settings-navigation";label:I18n.tr("Weather settings");kind:"navigate";onActivated:root.navigate("weather")}

    }
    ContentSection {
        title: I18n.tr("Automatic hiding")
        ConfigSwitch {
            text:I18n.tr("Automatically hide when inactive")
            checked:Rosa.IslandConfig.s("idleAutoHide")
            onToggled:value=>Rosa.IslandConfig.setStyle("idleAutoHide",value)
        }
        SettingsFormRow {
            Layout.fillWidth:true;spacing:14
            enabled:Rosa.IslandConfig.s("idleAutoHide")
            CFText{font.family:'SF Pro Text';Layout.fillWidth:true;text:I18n.tr("Inactivity delay (seconds)");font.pixelSize:13;color:Theme.textPrimary}
            TahoeField {
                Layout.preferredWidth:100
                text:String(Rosa.IslandConfig.s("idleHideSeconds"))
                validator:IntValidator{bottom:0;top:3600}
                selectByMouse:true
                onEditingFinished:if(acceptableInput)Rosa.IslandConfig.setStyle("idleHideSeconds",Number(text))
            }
        }
    }
    
    ContentSection{title:I18n.tr("Calls & Privacy")
        ConfigSwitch{text:I18n.tr("Show privacy indicator");checked:Rosa.IslandConfig.s("privacy");onToggled:value=>Rosa.IslandConfig.setStyle("privacy",value)}
        ConfigSwitch{text:I18n.tr("Use classic call bubble");checked:Rosa.IslandConfig.s("voiceClassic");onToggled:value=>Rosa.IslandConfig.setStyle("voiceClassic",value)}
        ConfigSwitch{text:I18n.tr("Show call duration");checked:Rosa.IslandConfig.s("voiceDuration");onToggled:value=>Rosa.IslandConfig.setStyle("voiceDuration",value)}
        ConfigSwitch{text:I18n.tr("Reserve the clock space");checked:Rosa.IslandConfig.s("reserveClockSpace");onToggled:value=>Rosa.IslandConfig.setStyle("reserveClockSpace",value)}
        SettingsFormRow{Layout.fillWidth:true
            Text{Layout.fillWidth:true;text:I18n.tr("Call presentation");color:Theme.textPrimary;font.family:'SF Pro Text';font.pixelSize:13}
            TahoeCombo{model:[I18n.tr("Automatic"),I18n.tr("Expanded"),I18n.tr("Side indicator")];currentIndex:["auto","focus","minimized"].indexOf(Rosa.IslandConfig.s("voiceLayout"));onActivated:index=>Rosa.IslandConfig.setStyle("voiceLayout",["auto","focus","minimized"][index])}
        }
    }
    property bool advancedOptions:false
    ContentSection{title:I18n.tr("Advanced")
        ConfigSwitch{text:I18n.tr("Show advanced activity and animation controls");checked:root.advancedOptions;onToggled:value=>root.advancedOptions=value}
    }
    Repeater {
        model: root.advancedOptions ? Rosa.IslandConfig.groups:[]
        ContentSection {
            id: group
            required property var modelData
            title: Rosa.IslandConfig.groupTitle(group.modelData.key)
            Repeater {
                model: group.modelData.names.filter(name=>name!=="eatPopups" && !["privacy","voiceClassic","voiceDuration","reserveClockSpace","voiceLayout","enabled","idleAutoHide","idleHideSeconds","dashboardEnabled","dashboardCamera","dashboardWeatherLocation"].includes(name) && !["surfaceMode","externalSurfaceMode","shelfMaterial","shelfWidth","shelfHeight","shelfSlot1","shelfSlot2","shelfSlot3","shelfSlot4","shelfWeight1","shelfWeight2","shelfWeight3","shelfWeight4"].includes(name))
                Loader {
                    id: option
                    required property string modelData
                    readonly property var spec: Rosa.IslandConfig.spec[modelData]
                    Layout.fillWidth: true
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: spec.type === "bool" ? boolControl : spec.type === "int" ? intControl : pickControl
                    Component {
                        id: boolControl
                        ConfigSwitch {
                            text: Rosa.IslandConfig.optTitle(option.modelData)
                            checked: Rosa.IslandConfig.s(option.modelData)
                            onToggled: function(v) { Rosa.IslandConfig.setStyle(option.modelData,v) }
                        }
                    }
                    Component {
                        id: intControl
                        ConfigSlider {
                            text: Rosa.IslandConfig.optTitle(option.modelData)
                            from: option.spec.min
                            to: option.spec.max
                            value: Rosa.IslandConfig.s(option.modelData)
                            onMoved: function(v) { Rosa.IslandConfig.setStyle(option.modelData,v) }
                        }
                    }
                    Component {
                        id: pickControl
                        SettingsFormRow {
                            CFText {font.family:'SF Pro Text';
                                text: Rosa.IslandConfig.optTitle(option.modelData)
                                color: Theme.textPrimary
                                font.pixelSize: 13
                                Layout.fillWidth: true
                            }
                            TahoeCombo {
                                model: option.spec.values.map(function(v){return option.modelData === "voiceLayout" && v === "auto" ? "Automatic (minimize beside media)" : Rosa.IslandConfig.valueTitle(v)})
                                currentIndex: option.spec.values.indexOf(Rosa.IslandConfig.s(option.modelData))
                                onActivated: function(i) { Rosa.IslandConfig.setStyle(option.modelData,option.spec.values[i]) }
                            }
                        }
                    }
                }
            }
        }
    }
}
