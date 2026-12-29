// YEMI-Shell: the closed island with nothing else on it: the bot at the right end, the rest free (bot.js).
import QtQuick
import "bot.js" as B

Item {
    id: bot
    property alias mood: face.mood
    property alias moving: face.moving
    property alias t: face.t
    property alias lids: face.lids
    property alias drawn: face.drawn
    property real notch: 1                 // 0 the capsule, in between on the way from one to the other
    BotFace { id: face; objectName: "botFace"; unit: bot.height / B.TALL; width: implicitWidth; height: implicitHeight
        x: B.place(bot.notch, bot.width, bot.height) - width / 2; y: (bot.height - height) / 2 }
}
