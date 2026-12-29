// YEMI-Shell: what the board under the bar's date knows (docs/BAR.md, step 6): the events of the shell's own calendar and of Online
// Accounts, and the shell's one list of notifications. `open`: it is on screen, so everything in it counts as read, the bell leaves,
// and a new one lands straight in the list without a preview (NotifService.centerOpened). `live`: it has to draw them.
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../../modules/pill/Singletons" as PillS
import "../../../services" as QsServices
import "../../../services/repeats.js" as RP
import "../notchhome/notchhome.js" as NH
import "../notchnotif/notchnotif.js" as N
import "barboard.js" as B

Scope {
    id: root
    property bool open: false
    property bool live: false
    onOpenChanged: { NotifService.centerOpened = open; if (open) QsServices.OnlineCalendars.refresh() }
    Component.onDestruction: if (open) NotifService.centerOpened = false

    // the calendar
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.live }
    property date day: clock.date
    readonly property string today: NH.isoDate(day.getFullYear(), day.getMonth(), day.getDate())
    readonly property var span: RP.windowAround(B.dateOf(today))
    property var events: live ? RP.expand(PillS.Events.events, span.from, span.to).concat(QsServices.OnlineCalendars.events) : []

    // the notifications
    readonly property bool hidden: !SettingsPreferences.canPreview()
    readonly property bool quiet: NotifService.dndEnabled
    // Taking some away is one change: on the way there the list does not know when they came, and they would jump to the front.
    property bool busy: false
    property var held: []
    function atOnce(f) { held = stacks; busy = true; f(); busy = false }
    readonly property var stacks: busy ? held : live ? B.stacks(NotifService.appGroupsList, NotifService.systemGroupsList, n => NotifService.receivedTime(n), hidden) : []
    readonly property int total: B.total(stacks)
    readonly property var byKey: { const by = {}; for (const s of stacks) for (const c of s.cards) by[c.key] = c; return by }
    property double now: Date.now()
    Timer { interval: 15000; repeat: true; triggeredOnStart: true; running: root.live; onTriggered: root.now = Date.now() }
    function age(card) { return N.age(card.at, Math.max(now, card.at)) }
    function picture(card) { return LayeredIcons.notificationIcon(card.n) || "" }

    property var drafts: ({})                 // key: a reply that is not sent yet
    property var notes: ({})                  // key: what a card says in place of its words, until its sender changes it
    function note(key, text) { const n = Object.assign({}, notes); if (text) n[key] = { text: text, at: byKey[key].at }; else delete n[key]; notes = n }
    function noteOf(card) { const n = notes[card.key]; return n && n.at === card.at ? n.text : "" }
    onByKeyChanged: if (live) { for (const k in drafts) if (!byKey[k]) delete drafts[k]; for (const k in notes) if (!byKey[k]) delete notes[k] }

    signal leave()                            // it went to an app: the board makes way
    function reply(key, text) {
        const c = byKey[key], words = String(text).trim();
        if (!c || !c.chat || !words) return false;
        delete drafts[key];
        note(key, "You: " + words);
        c.n.sendInlineReply(words);
        return true;
    }
    function dismiss(key) { const c = byKey[key]; if (c) atOnce(() => NotifService.dismissNotification(c.n)) }
    function clearApp(app) { const s = stacks.find(s => s.app === app); if (s) atOnce(() => NotifService.dismissGroup(s.cards.map(c => c.n))) }
    function clearAll() { atOnce(() => NotifService.dismissAll()) }
    // To its window. What was opened is done with; it goes a moment later, for its sender must still be there when it is told.
    function openIt(key) {
        const c = byKey[key];
        if (!c) return;
        if (NotifService.activateNotification(c.n)) { gone(key, 4000); leave() }
        else { note(key, "There is nothing to open"); calm.key = key; calm.restart() }
    }
    function act(key, i) {
        const c = byKey[key], a = c ? c.acts[i] : null;
        if (!a) return;
        const stays = c.n.resident === true;  // a player's Next: its card stays
        a.invoke();
        if (!stays) gone(key, 0);
    }
    Timer { id: calm; property string key: ""; interval: 2600; onTriggered: root.note(key, "") }
    // By its place in the service's own list: the board may be closed by then, and its sender may have closed it.
    property var going: []
    function gone(key, ms) { const c = byKey[key]; if (!c) return; if (ms === 0) return dismiss(key); going = going.concat([{ id: c.n.id, at: c.at, due: Date.now() + ms }]); sweep.restart() }
    Timer { id: sweep; interval: 4100
        onTriggered: {
            const due = root.going.filter(g => g.due <= Date.now()); root.going = root.going.filter(g => g.due > Date.now());
            for (const list of [NotifService.appGroupsList, NotifService.systemGroupsList]) for (const g of list) for (const n of g.items)
                if (due.some(d => d.id === n.id && d.at === NotifService.receivedTime(n))) Qt.callLater(NotifService.dismissNotification, n);
            if (root.going.length) restart();
        } }
}
