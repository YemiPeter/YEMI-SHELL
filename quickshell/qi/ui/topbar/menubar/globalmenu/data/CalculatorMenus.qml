pragma Singleton
// From Quickintosh (GPL-3.0-or-later), ui/topbar/menubar/globalmenu/data/CalculatorMenus.qml @ assembled; see qi/NOTICE.
import QtQuick
import qs.qi.services
QtObject {
 function item(label,action){return {label:I18n.tr(label),command:['quickintosh-calculator',action]}}
 readonly property var menus:[
  {label:I18n.tr('Edit'),items:[item('Copy Result','copy'),item('Paste','paste'),{separator:true},item('Clear','clear')]},
  {label:I18n.tr('View'),items:[item('Basic','basic'),item('Scientific','scientific'),item('Programmer','programmer'),{separator:true},item('Convert','convert'),item('RPN Mode','rpn'),item('Show History','history'),item('Math Notes','notes')]},
  {label:I18n.tr('Window'),items:[item('Minimize','minimize'),item('Close Window','close')]},
  {label:I18n.tr('Help'),items:[{label:I18n.tr('Calculator User Guide'),command:['xdg-open','https://support.apple.com/en-ge/guide/calculator/welcome/12.0/mac/26']}]}
 ]
}
