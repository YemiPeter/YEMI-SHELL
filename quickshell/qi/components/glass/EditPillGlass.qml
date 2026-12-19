// From Quickintosh (GPL-3.0-or-later), components/glass/EditPillGlass.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import qs.qi.components.glass

// One material for both panel editing actions; the owning panel supplies only
// its registered scene backdrop, never an extra opaque/tinted rectangle.
BoxGlass {
 objectName:'panel-edit-material'
 height:28
 radius:14
 color:'transparent'
 light:'transparent'
 rimStrength:1
}
