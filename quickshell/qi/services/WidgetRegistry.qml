pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/WidgetRegistry.qml @ assembled; see qi/NOTICE.

import QtQuick
import Quickshell
import qs.qi.services

Singleton {
    id: root

    reloadableId: "widgetRegistry"

    readonly property var types: [
{"type": "musicsticker", "title": "Music", "file": "MusicSticker", "sizes": ["s", "m", "l", "square", "wide", "tall"], "icon": "notch/music.svg", "tint": "#ff375f", "variants": [{"key": "card", "title": "Music card", "sizes": ["l"]}, {"key": "disc", "title": "Spinning record", "sizes": ["l"]}]},
{"type": "textsticker", "title": "Styled Text", "file": "TextSticker", "sizes": ["s", "m", "l", "banner", "wide", "tall", "square"], "icon": "notch/type.svg", "tint": "#af52de", "variants": [{"key": "modern", "title": "Modern", "sizes": ["m"]}, {"key": "typewriter", "title": "Typewriter", "sizes": ["m"]}, {"key": "neon", "title": "Neon", "sizes": ["m"]}]},
{"type": "lyricssticker", "title": "Live Lyrics", "file": "LyricsSticker", "sizes": ["s", "m", "l", "banner", "wide", "tall", "square"], "icon": "notch/file-text.svg", "tint": "#30b0c7", "variants": [{"key": "line", "title": "Current line", "sizes": ["m"]}, {"key": "stacked", "title": "Surrounding lines", "sizes": ["l"]}, {"key": "karaoke", "title": "Line progress", "sizes": ["m"]}]},
        {type:'personalclock',title:I18n.tr('Clock'),file:'PersonalClock',sizes:['s','m','l','wide','banner','tall','square'],icon:'notch/clock.svg',tint:'#0a84ff'},
{"type": "display", "title": "Display", "file": "DisplayUtility", "sizes": ["s", "m"], "icon": "sun-small.svg", "tint": "#0a84ff"},
{"type": "storageinfo", "title": "Storage", "file": "StorageinfoUtility", "sizes": ["s", "m"], "icon": "notch/database.svg", "tint": "#0a84ff"},
{"type": "systeminfo", "title": "Activity", "file": "SysteminfoUtility", "sizes": ["s", "m"], "icon": "notch/zap.svg", "tint": "#0a84ff"},
{"type": "microphone", "title": "Microphone", "file": "MicrophoneUtility", "sizes": ["s", "m"], "icon": "notch/mic.svg", "tint": "#0a84ff"},
{"type": "shortcuts", "title": "Shortcuts", "file": "ShortcutsUtility", "sizes": ["s", "m"], "icon": "notch/zap.svg", "tint": "#0a84ff"},
        { type: "clock",    title: I18n.tr("Clock"),       file: "ClockWidget",    sizes: ["s", "m"],           icon: "notch/clock.svg",        tint: "#ff9f0a",
          variants: [
              { key: "analog",  title: I18n.tr("Analog"),  sizes: ["s"] },
              { key: "digital", title: I18n.tr("Digital"), sizes: ["s", "m"] }
          ] },
        { type: "calendar", title: I18n.tr("Calendar"),    file: "CalendarWidget", sizes: ["s", "m", "l"], icon: "notch/calender.svg",     tint: "#ff453a" },
        { type: "weather",  title: I18n.tr("Weather"),     file: "WeatherWidget",  sizes: ["s", "m", "l"], icon: "weather/cloud-sun.svg",  tint: "#0a84ff" },
        { type: "tasks",    title: I18n.tr("Tasks"),       file: "TasksWidget",    sizes: ["s", "m", "l"], icon: "notch/check-circle.svg", tint: "#ff9f0a" },
        { type: "notes",    title: I18n.tr("Notes"),       file: "NotesWidget",    sizes: ["s", "m", "l"], icon: "notch/book.svg",         tint: "#ffd60a" },
        { type: "battery",  title: I18n.tr("Battery"),     file: "BatteryWidget",  sizes: ["s", "m", "l"],      icon: "notch/battery.svg",      tint: "#30d158" },
        { type: "media",    title: I18n.tr("Now Playing"), file: "MediaWidget",    sizes: ["s", "m", "l"], icon: "notch/disc.svg",         tint: "#ff375f" },
        { type: "timer",    title: I18n.tr("Timer"),       file: "TimerWidget",     sizes: ["s", "m"],           icon: "notch/clock.svg",      tint: "#ff9f0a" },
        { type: "stopwatch", title: I18n.tr("Stopwatch"),  file: "StopwatchWidget", sizes: ["s", "m"],           icon: "notch/crosshair.svg",  tint: "#ff9f0a" },
        { type: "focus",    title: I18n.tr("Focus"),       file: "FocusWidget",     sizes: ["s", "m"],           icon: "notch/target.svg",     tint: "#ff453a" },
        { type: "quote",    title: I18n.tr("Quote of the Day"), file: "QuoteWidget", sizes: ["m", "l"],           icon: "notch/message-square.svg", tint: "#bf5af2" },
        { type: "volume",   title: I18n.tr("Volume"),      file: "VolumeWidget",    sizes: ["s", "m"],           icon: "notch/volume-2.svg",   tint: "#0a84ff" },
        { type: "bluetooth", title: I18n.tr("Bluetooth"),  file: "BluetoothWidget", sizes: ["s", "m", "l"],      icon: "notch/bluetooth.svg",  tint: "#0a84ff" },
        { type: "worldclock", title: I18n.tr("World Clock"), file: "WorldClockWidget", sizes: ["m", "l"],   icon: "notch/clock.svg",      tint: "#ff9f0a" },
        { type: "image",    title: I18n.tr("Media"),       file: "ImageWidget",     sizes: ['s','m','l','portrait','banner','wide','tall','square'],      icon: "notch/image.svg",      tint: "#30d158" }
    ]

    readonly property var galleryTypes:types.filter(t=>!['personalclock','microphone','shortcuts'].includes(t.type))
    readonly property var sizeLabels: ({portrait:"Portrait",banner:"Banner",wide:"Wide",tall:"Tall",square:"Extra Large", s: I18n.tr("Small"), m: I18n.tr("Medium"), l: I18n.tr("Large") })

    readonly property var legacy: ({
        digital:   { type: "clock",   variant: "digital" },
        resources: { type: "battery", variant: "" },
        ram:       { type: "battery", variant: "" },
        cpu:       { type: "battery", variant: "" },
        storage:   { type: "battery", variant: "" },
        network:   { type: "battery", variant: "" }
    })

    function resolve(widget) {
        var alias = root.legacy[widget.type]
        var type = alias ? alias.type : widget.type
        var variants = root.variantsOf(type)
        var variant = alias ? alias.variant : (widget.variant || "")
        if (variant === "" && variants.length > 0) variant = variants[0].key
        return { type: type, variant: variant }
    }

    function variantsOf(type) {
        var i = root.info(type)
        if (i && i.variants) return i.variants
        return [{ key: "", title: i ? i.title : type, sizes: i ? i.sizes : ["s"] }]
    }

    function tilesOf(type) {
        if(type==='clock')return [{type:'clock',size:'s',variant:'analog',label:I18n.tr('Analog')},{type:'clock',size:'m',variant:'digital',label:I18n.tr('Digital')}].concat(root.tilesOf('personalclock').map(tile=>Object.assign({type:'personalclock'},tile)))
        if(type==='image')return [{size:'m',variant:'',label:I18n.tr('Media')}]
        if(type==='personalclock')return [
            {size:'m',variant:'classic',label:I18n.tr('Classic')},
            {size:'l',variant:'stacked',label:I18n.tr('Stacked')},
            {size:'m',variant:'minimal',label:I18n.tr('Minimal')}
        ]
        var variants = root.variantsOf(type)
        var tiles = []
        variants.forEach(function(v) {
            v.sizes.forEach(function(size) {
                var label = root.sizeLabels[size]
                if (variants.length > 1) label = v.sizes.length > 1 ? v.title + " " + label : v.title
                tiles.push({ size: size, variant: v.key, label: label })
            })
        })
        return tiles
    }

    function info(type) {
        for (var i = 0; i < root.types.length; i++) {
            if (root.types[i].type === type) return root.types[i]
        }
        return null
    }

    function fileOf(type) {
        var i = root.info(type)
        return i ? i.file : ""
    }

    function sizesOf(type, variant) {
        if(['musicsticker','textsticker','lyricssticker'].includes(type))return root.info(type).sizes
        var list = root.variantsOf(type)
        for (var i = 0; i < list.length; i++) {
            if (list[i].key === variant) return list[i].sizes
        }
        return list[0].sizes
    }
}
