// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/SpotlightPage.qml @ assembled; see qi/NOTICE.
import qs.qi.settingsapp
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.qi.services
import qs.qi.components
import qs.qi.ui.settings.widgets

ContentPage {
    id: root

    readonly property var _systemActionTitles: [
        I18n.tr("Screenshot région"), I18n.tr("Screenshot écran"), I18n.tr("Screenshot fenêtre"),
        I18n.tr("Sélecteur de couleur"), "Google Lens", "Lock", "Sleep", "Hibernate",
        "Reboot", I18n.tr("Redémarrer vers le BIOS"), "Shutdown", I18n.tr("Déconnexion"),
        "Vider le presse-papier", I18n.tr("Fond d'écran aléatoire"), I18n.tr("Réindexer les fichiers")
    ]

    function _isActionEnabled(title) {
        return ShellConfig.options.spotlight.disabledActions.indexOf(title) === -1
    }

    function _setActionEnabled(title, enabled) {
        var list = ShellConfig.options.spotlight.disabledActions.slice()
        var idx = list.indexOf(title)
        if (enabled && idx !== -1) list.splice(idx, 1)
        if (!enabled && idx === -1) list.push(title)
        ShellConfig.options.spotlight.disabledActions = list
    }

    ContentSection {
        title: I18n.tr("Sources de résultats")

        ConfigSwitch {
            Layout.fillWidth: true
            text: I18n.tr("Applications")
            checked: ShellConfig.options.spotlight.sources.applications
            onToggled: function(v) { ShellConfig.options.spotlight.sources.applications = v }
        }

        ConfigSwitch {
            Layout.fillWidth: true
            text: I18n.tr("Fichiers")
            checked: ShellConfig.options.spotlight.sources.files
            onToggled: function(v) { ShellConfig.options.spotlight.sources.files = v }
        }

        ConfigSwitch {
            Layout.fillWidth: true
            text: I18n.tr("Actions système")
            checked: ShellConfig.options.spotlight.sources.actions
            onToggled: function(v) { ShellConfig.options.spotlight.sources.actions = v }
        }

    }

    ContentSection {
        title: I18n.tr("Presse-papier")

        ConfigSwitch {
            Layout.fillWidth: true
            text: I18n.tr("Historique du texte copié")
            checked: ShellConfig.options.spotlight.clipboard.enableText
            onToggled: function(v) { ShellConfig.options.spotlight.clipboard.enableText = v }
        }

        ConfigSwitch {
            Layout.fillWidth: true
            text: I18n.tr("Historique des images copiées")
            checked: ShellConfig.options.spotlight.clipboard.enableImage
            onToggled: function(v) { ShellConfig.options.spotlight.clipboard.enableImage = v }
        }

        ConfigSlider {
            Layout.fillWidth: true
            text: I18n.tr("Nombre d'entrées conservées")
            value: ShellConfig.options.spotlight.clipboard.maxEntries
            from: 10
            to: 300
            decimals: 0
            onMoved: function(v) { ShellConfig.options.spotlight.clipboard.maxEntries = Math.round(v) }
        }
    }



        
    ContentSection {
        title: I18n.tr("Raccourcis rapides")

        Repeater {
            model: [
                { key: "calc",   label: I18n.tr("Calculatrice") },
                { key: "search", label: I18n.tr("Recherche web") },
                { key: "wall",   label: I18n.tr("Fonds d'écran") },
                { key: "emoji",  label: I18n.tr("Emoji") },
                { key: "sh",     label: I18n.tr("Commande shell") },
                { key: "todo",   label: I18n.tr("Tâches") }
            ]

            RowLayout {
                id: _aliasRow;Layout.minimumHeight:48
                required property var modelData
                Layout.fillWidth: true
                spacing: 14

                CFText {font.family:'SF Pro Text';
                    text: _aliasRow.modelData.label
                    font.pixelSize:13
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 32
                    radius: 7
                    color: (Theme.isLight ? '#10000000':'#18ffffff')
                    border.color: _aliasInput.activeFocus ? "#3478f6" : "#14ffffff"
                    border.width: 1

                    TextInput {font.family:'SF Pro Text';
                        id: _aliasInput
                        anchors.fill: parent
                        anchors.margins: 8
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.textPrimary
                        font.pixelSize:13
                        maximumLength: 3
                        text: ShellConfig.options.spotlight.aliases[_aliasRow.modelData.key]
                        onEditingFinished: {
                            if (text.length === 0) {
                                text = ShellConfig.options.spotlight.aliases[_aliasRow.modelData.key]
                                return
                            }
                            ShellConfig.options.spotlight.aliases[_aliasRow.modelData.key] = text
                        }
                    }
                }
            }
        }
    }

    ContentSection {
        title: I18n.tr("Indexation des fichiers")

        SettingsFormRow {
            Layout.fillWidth: true
            spacing: 14

            CFText {font.family:'SF Pro Text';
                text: I18n.tr("Dossier des fonds d'écran")
                font.pixelSize:13
                color: Theme.textPrimary
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.preferredWidth: 220
                Layout.minimumWidth: 140
                Layout.preferredHeight: 32
                radius: 7
                color: (Theme.isLight ? '#10000000':'#18ffffff')
                border.color: _wallDirInput.activeFocus ? "#3478f6" : "#14ffffff"
                border.width: 1

                TextInput {font.family:'SF Pro Text';
                    id: _wallDirInput
                    anchors.fill: parent
                    anchors.margins: 8
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textPrimary
                    font.pixelSize: 12
                    clip: true
                    text: ShellConfig.options.spotlight.indexing.wallpaperDir
                    onEditingFinished: ShellConfig.options.spotlight.indexing.wallpaperDir = text
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            CFText {font.family:'SF Pro Text';
                text: I18n.tr("Dossiers exclus de la recherche")
                font.pixelSize:13
                color: Theme.textPrimary
                Layout.fillWidth: true
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: ShellConfig.options.spotlight.indexing.excludePaths

                    Rectangle {
                        id: _excludeChip
                        required property string modelData
                        required property int index
                        width: _excludeLabel.implicitWidth + 34
                        height: 26
                        radius: 13
                        color: (Theme.isLight ? '#10000000':'#18ffffff')

                        CFText {font.family:'SF Pro Text';
                            id: _excludeLabel
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: _excludeChip.modelData
                            font.pixelSize: 12
                            color: Theme.textPrimary
                        }

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            color: _removeExcludeMouse.containsMouse ? "#40ff453a" : "transparent"

                            CFVI {
                                anchors.centerIn: parent
                                width: 8
                                height: 8
                                icon: "notch/x.svg"
                            }

                            MouseArea {
                                id: _removeExcludeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    var list = ShellConfig.options.spotlight.indexing.excludePaths.slice()
                                    list.splice(_excludeChip.index, 1)
                                    ShellConfig.options.spotlight.indexing.excludePaths = list
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: _addExcludeButton
                    width: 30
                    height: 26
                    radius: 13
                    color: _addExcludeMouse.containsMouse ? "#24ffffff" : (Theme.isLight ? '#10000000':'#18ffffff')
                    border.color: "#14ffffff"
                    border.width: 1
                    visible: !_addExcludeField.visible

                    CFVI {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        icon: "notch/plus.svg"
                    }

                    MouseArea {
                        id: _addExcludeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            _addExcludeButton.visible = false
                            _addExcludeField.visible = true
                            _addExcludeField.forceActiveFocus()
                        }
                    }
                }

                Rectangle {
                    id: _addExcludeField
                    visible: false
                    width: 120
                    height: 26
                    radius: 13
                    color: (Theme.isLight ? '#10000000':'#18ffffff')
                    border.color: "#3478f6"
                    border.width: 1

                    TextInput {font.family:'SF Pro Text';
                        id: _addExcludeInput
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.textPrimary
                        font.pixelSize: 12
                        onAccepted: {
                            if (text.trim().length > 0) {
                                var list = ShellConfig.options.spotlight.indexing.excludePaths.slice()
                                list.push(text.trim())
                                ShellConfig.options.spotlight.indexing.excludePaths = list
                            }
                            text = ""
                            _addExcludeField.visible = false
                            _addExcludeButton.visible = true
                        }
                        onActiveFocusChanged: {
                            if (!activeFocus) {
                                _addExcludeField.visible = false
                                _addExcludeButton.visible = true
                            }
                        }
                    }

                    function forceActiveFocus() { _addExcludeInput.forceActiveFocus() }
                }
            }
        }

        SettingsFormRow {
 property bool suppressSeparatorAfter:true
            Layout.fillWidth: true
            spacing: 14

            CFText {font.family:'SF Pro Text';
                text: I18n.tr("Réindexation incrémentale")
                font.pixelSize:13
                color: Theme.textPrimary
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            CFText {font.family:'SF Pro Text';
                text: I18n.tr("Toutes les ") + ShellConfig.options.spotlight.indexing.incrementalMinutes + " min"
                gray: true
                font.pixelSize: 13
            }
        }

        ConfigSlider {
            Layout.fillWidth: true
            value: ShellConfig.options.spotlight.indexing.incrementalMinutes
            from: 1
            to: 60
            decimals: 0
            onMoved: function(v) { ShellConfig.options.spotlight.indexing.incrementalMinutes = Math.round(v) }
        }

        SettingsFormRow {
 property bool suppressSeparatorAfter:true
            Layout.fillWidth: true
            spacing: 14

            CFText {font.family:'SF Pro Text';
                text: I18n.tr("Réindexation complète")
                font.pixelSize:13
                color: Theme.textPrimary
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            CFText {font.family:'SF Pro Text';
                text: I18n.tr("Toutes les ") + ShellConfig.options.spotlight.indexing.fullReindexHours + " h"
                gray: true
                font.pixelSize: 13
            }
        }

        ConfigSlider {
            Layout.fillWidth: true
            value: ShellConfig.options.spotlight.indexing.fullReindexHours
            from: 1
            to: 72
            decimals: 0
            onMoved: function(v) { ShellConfig.options.spotlight.indexing.fullReindexHours = Math.round(v) }
        }
    }



        
    ContentSection {
        title: I18n.tr("Actions système")

        Repeater {
            model: root._systemActionTitles

            ConfigSwitch {
                id: _actionRow
                required property string modelData
                Layout.fillWidth: true
                text: modelData
                checked: root._isActionEnabled(modelData)
                onToggled: function(v) { root._setActionEnabled(_actionRow.modelData, v) }
            }
        }
    }

    
}
