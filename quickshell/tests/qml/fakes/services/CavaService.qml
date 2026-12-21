pragma Singleton
// Fake of services/CavaService for the qi tests: counts subscribers, points set by the test.
import QtQuick
import Quickshell

Singleton {
    property int _subscribers: 0
    readonly property bool active: _subscribers > 0
    property list<real> points: []
    function subscribe() { _subscribers++ }
    function unsubscribe() { _subscribers = Math.max(0, _subscribers - 1) }
}
