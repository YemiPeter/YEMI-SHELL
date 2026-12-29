// YEMI-Shell: the bot's side of a flip: where the closed island has it (../notchbot), looking at what comes. Nothing, when the island had
// something else on it.
import QtQuick
import "../notchbot" as Bot
import "../notchbot/bot.js" as B

Item {
    id: side
    required property Item host
    width: host.width; height: host.height
    Bot.BotFace {
        visible: side.host.bot
        unit: side.host.h / B.TALL; width: implicitWidth; height: implicitHeight
        moving: false; mood: side.host.mood; t: side.host.moodT
        x: B.place(side.host.notch, side.width, side.host.h) - width / 2
        y: (side.host.notch ? side.host.h : side.height) / 2 - height / 2
    }
}
