// YEMI-Shell: flip 1 of 4: the bot rolls to the left end, turns over and is the battery; the words and the numbers turn over in their places.
import QtQuick
import "../notchbot" as Bot
import "../notchbot/bot.js" as B
import "flip.js" as F

Item {
    id: way
    required property Item host
    readonly property real t: host.t
    readonly property real run: F.run(t)
    readonly property real coin: F.coin(t)
    readonly property bool there: t < F.SHUT          // on the way in; on the way out only the small row is left to turn
    width: host.width; height: host.height
    component Over: Rotation { property Item of; property real by; origin.y: of.height / 2; axis: Qt.vector3d(1, 0, 0); angle: by; distanceToPlane: 700 }
    component Coin: Rotation { property Item of; property real by; origin.x: of.width / 2; axis: Qt.vector3d(0, 1, 0); angle: by; distanceToPlane: 1200 }

    FlipSay {
        id: say
        host: way.host
        small.visible: say.notch && (way.there || way.coin > 90)
        small.transform: [Over { of: say.small; by: way.there ? -F.edge(way.t, 3) : 0 }, Coin { of: say.small; by: way.there ? 0 : 180 - way.coin }]
        smallNumber.transform: Over { of: say.smallNumber; by: -F.edge(way.t, 3) }
        battery.visible: way.coin >= 90 && (!say.notch || say.o > 0.02)
        battery.opacity: way.there ? 1 : say.large
        battery.transform: Coin { of: say.battery; by: way.coin - 180 }
        words.opacity: way.there ? 1 : F.words(way.t)
        words.transform: Over { of: say.words; by: way.there ? -F.edge(way.t, 2) : 0 }
        number.opacity: way.there ? 1 : say.large
        number.transform: Over { of: say.number; by: -F.edge(way.t, 1) }
    }
    Bot.BotFace {
        id: bot
        readonly property real endX: say.notch ? F.mix(say.small.x + say.small.width / 2, say.battery.x + say.battery.width / 2, say.o) : say.battery.x + say.battery.width / 2
        readonly property real endY: say.notch ? F.mix(say.h / 2, say.middle, say.o) : say.middle
        visible: way.host.bot && way.coin < 90
        unit: say.h / B.TALL; width: implicitWidth; height: implicitHeight
        moving: false; mood: way.host.mood; t: way.host.moodT
        x: F.mix(B.place(say.notch, way.width, say.h), endX, way.run) - width / 2
        y: F.mix((say.notch ? say.h : way.height) / 2, endY, way.run) - height / 2
        rotation: -360 * way.run
        transform: Coin { of: bot; by: way.coin }
    }
}
