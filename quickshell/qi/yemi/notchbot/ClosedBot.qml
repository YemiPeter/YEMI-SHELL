// YEMI-Shell: the closed island with nothing else on it (bot.js). The notch: the bot at the left end, the dots at the right, the
// middle free. The capsule: the bot alone, in the middle.
import QtQuick
import "bot.js" as B

Item {
    id: bot
    property alias mood: face.mood
    property alias moving: face.moving
    property alias t: face.t
    property alias lids: face.lids
    property alias drawn: face.drawn
    property bool notch: true
    property bool music: false
    readonly property var at: B.place(notch, width, height)
    readonly property real unit: height / B.TALL
    BotFace { id: face; objectName: "botFace"; unit: bot.unit; width: implicitWidth; height: implicitHeight; x: bot.at.face - width / 2; y: (bot.height - height) / 2 }
    SoundDots { objectName: "botDots"; visible: bot.at.both; music: bot.music; moving: bot.moving; unit: bot.unit; width: implicitWidth; height: implicitHeight
        x: bot.at.dots - width / 2; y: (bot.height - height) / 2 }
}
