// YEMI-Shell: Settings → Dynamic Island, "Face": the row that opens the page of the resting island's face, its expressions and
// what it does when something happens (IslandFacePage.qml). Mac style only: that is where the island rests with a face.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look

Look.Section {
    id: card
    objectName: "yemiFace"
    signal openPage(string page)
    title: "Face"
    Look.LinkRow {
        objectName: "faceLink"
        Layout.fillWidth: true
        label: "What the face does"
        hint: "Its eyes and mouth, when nothing is going on and when something starts"
        onOpened: card.openPage("island-face")
    }
}
