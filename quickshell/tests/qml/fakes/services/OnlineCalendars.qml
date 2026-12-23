pragma Singleton
import QtQuick
import Quickshell

// Fake of services/OnlineCalendars.qml: events from Online Accounts, set by the tests.
Singleton {
    property var events: []
    property var calendars: []
    property bool ok: true
    property string error: ""
    property int refreshes: 0
    property int accountsOpened: 0
    function refresh() { refreshes++ }
    function openAccounts() { accountsOpened++ }
}
