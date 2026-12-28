pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/StatusMenuState.qml @ assembled; see qi/NOTICE.
import QtQml
QtObject {
    property var activeMenu:null
    function activate(menu) {
        if(activeMenu===menu)return
        const previous=activeMenu
        activeMenu=menu
        if(previous)previous.closeRequested()
    }
    function release(menu) {if(activeMenu===menu)activeMenu=null}
}
