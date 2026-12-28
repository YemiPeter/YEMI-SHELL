// YEMI-Shell: Settings → Dynamic Island → Face: the page behind that row (FaceCard.qml). What is on it: FaceScripts.qml.
import QtQuick
import QtQuick.Layouts
import qs.qi.ui.settings.widgets

ContentPage {
    pageTitle: "Island face"
    FaceScripts { objectName: "faceScripts"; Layout.fillWidth: true }
}
