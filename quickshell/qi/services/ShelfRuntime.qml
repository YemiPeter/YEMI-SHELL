pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/ShelfRuntime.qml @ assembled; see qi/NOTICE.
import Quickshell
// The Python environment of the shelf helpers, for pages that need only one of
// them and must not create ShelfState.
Singleton{
 readonly property string python:'/usr/bin/python3'
}
