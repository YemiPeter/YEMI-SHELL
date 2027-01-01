pragma ComponentBehavior: Bound
// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/WallpaperPage.qml @ assembled; see qi/NOTICE.
// YEMI-Shell: no wallpaper engine or Workshop (the shell's own picker and settings only)
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import qs.qi.services
import qs.qi.settingsapp as Settings
import qs.qi.components
import qs.qi.ui.settings.widgets
import "../../../island-shelf"

Item {
    id: root
    // Keep the hit area outside the clipped viewport, even while the thumb expands.
    readonly property int scrollGutter: 22
    readonly property bool canGoBack: advanced || group !== ""
    property var forwardPages: []
    readonly property bool canGoForward: forwardPages.length > 0
    readonly property string sectionTitle: advanced ? I18n.tr("Options") : collection?.title || ""
    function snapshot() {
        return {group, advanced, text:search.text, sort:sort.currentIndex, offset:gallery.contentY}
    }
    function forward() {
        if (!canGoForward) return
        const state = forwardPages[0]
        forwardPages = forwardPages.slice(1)
        group = state.group
        advanced = state.advanced
        search.text = state.text
        query = state.text
        sort.currentIndex = state.sort
        Qt.callLater(()=>gallery.contentY = state.offset)
    }
    component GalleryBar: Settings.SettingsScrollBar {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
    }
    readonly property var prefs: WallpaperSettings.options
    property string display: ""
    property string activeTarget: "desktop"
    property string group: ""
    property string query: ""
    property bool advanced: false
    function refilter() {
        gallery.positionViewAtBeginning()
    }
    readonly property bool loading: !WallpaperLibrary.loaded
    readonly property string currentPath: WallpaperSettings.previewPath(display,activeTarget)
    readonly property var current: currentPath !== "" ? {
        path: currentPath,
        preview: currentPath,
        name: currentPath.split("/").pop().replace(/\.[^.]+$/,"")
    } : null
    readonly property var photos: WallpaperLibrary.personal.filter(p=>!p.video)
    readonly property var shipped: WallpaperLibrary.shipped
    readonly property var dynamic: shipped.concat(photos).filter(p=>/\b(light|dark|tahoe)\b/i.test(p.name) || /\.(gif|webp)$/i.test(p.path))
    readonly property var collections: [
        {id:"dynamic",title:I18n.tr("Dynamic Wallpapers"),items:dynamic},
        {id:"photos",title:I18n.tr("Your Photos"),items:[{add:true,name:I18n.tr("Add Photo…")}].concat(photos)},
        {id:"favorites",title:I18n.tr("Favorites"),items:photos.concat(shipped,WallpaperLibrary.personal.filter(p=>p.video)).filter(p=>prefs.favorites.includes(p.path))},
        {id:"shipped",title:I18n.tr("YEMI SHELL Collections"),items:shipped.filter(p=>!p.video)},
        {id:"video",title:I18n.tr("Videos"),items:WallpaperLibrary.personal.concat(shipped).filter(p=>p.video)},
        {id:"colors",title:I18n.tr("Colors"),items:["193350", "345991", "4089bd", "8ac6dc", "367a76", "8db389", "e4b64d", "e27547", "c44a65", "855a98", "332d4e", "222222", "767676", "e5e5e5"].map(c=>({color:"#"+c,name:"#"+c,path:(Quickshell.shellDir + "/qi")+"/assets/colors/"+c+".png"}))}
    ].filter(c=>c.items.length)
    readonly property var collection: collections.find(c=>c.id===group)
    readonly property var shown: {
        const list=(collection?.items || []).filter(p=>!p.add && p.name.toLowerCase().includes(query.toLowerCase()))
        return list.sort((a,b)=>sort.currentIndex===1 ? Number(b.version||0)-Number(a.version||0):a.name.localeCompare(b.name))
    }
    readonly property color panel: Theme.isLight ? "#0a000000":"#10ffffff"
    readonly property string title: current?.name && activeTarget==="desktop" ? current.name : currentPath.split("/").pop().replace(/\.[^.]+$/,"") || I18n.tr("Wallpaper")
    function browse(id) {
        forwardPages=[]
        query=""; search.clear(); group=id; sort.currentIndex=0
        advanced=false; gallery.positionViewAtBeginning()
    }
    function back() {
        if (!canGoBack) return
        forwardPages = [snapshot()].concat(forwardPages)
        if (advanced) advanced=false
        else group=""
    }
    function choose(item) {
        if (item.add) { file.open(); return }
        if (item.video && activeTarget!=="lockscreen") activeTarget="desktop"
        WallpaperSettings.apply(display,activeTarget,item)
    }
    function refresh() { WallpaperLibrary.refresh() }
    Component.onCompleted: {
        refresh()
        if (WallpaperSettings.isVideo(currentPath)) WallpaperLibrary.request(currentPath)
    }
    Connections {target:root;function onCurrentPathChanged(){if(WallpaperSettings.isVideo(root.currentPath))WallpaperLibrary.request(root.currentPath)}}
    Keys.onEscapePressed: back()
    Shortcut {
        sequence: "Alt+Up"
        enabled:root.visible && (!!root.group || root.advanced)
        onActivated:root.back()
    }
    FileDialog {
        id:file
        title:I18n.tr("Choose Wallpaper")
        nameFilters:["Images and Videos (*.jpg *.jpeg *.png *.webp *.gif *.avif *.mp4 *.webm *.mkv *.mov *.m4v)"]
        onAccepted:{const path=decodeURIComponent(selectedFile.toString().replace(/^file:\/\//,""));root.choose({path,video:WallpaperSettings.isVideo(path)})}
    }
    FolderDialog {
        id:folder
        onAccepted:{
            const path=decodeURIComponent(selectedFolder.toString().replace(/^file:\/\//,""))
            WallpaperSettings.addFolder(path)
        }
    }
    component LabelText: Text {
        font.family:"SF Pro Text"; font.pixelSize:13; color:Theme.textPrimary
        textFormat:Text.PlainText; elide:Text.ElideRight; verticalAlignment:Text.AlignVCenter
    }
    component Tile: AbstractButton {
        id:tile
        padding:0
        required property var modelData
        readonly property var p:modelData
        readonly property bool chosen:!!p.path && WallpaperSettings.sameWallpaper(root.currentPath,p.path)
        readonly property bool favorite:!!p.path && root.prefs.favorites.includes(p.path)
        hoverEnabled:true
        Accessible.name:p.name
        onClicked:root.choose(p)
        readonly property string thumbnailPath: p.path || ""
        function request(){if(thumbnailPath && !p.color) WallpaperLibrary.request(thumbnailPath)}
        onThumbnailPathChanged:request()
        onModelDataChanged:request()
        Component.onCompleted:request()
        background:Item{}
        contentItem:Item {
            Rectangle {
                anchors.fill:thumb; anchors.margins:-3; radius:9; color:"transparent"
                border.color:Theme.accent; border.width:tile.chosen || tile.activeFocus ? 2:0
            }
            CFClippingRect {
                id:thumb
                anchors {left:parent.left;right:parent.right;top:parent.top;bottom:parent.bottom;leftMargin:3;rightMargin:3;topMargin:4;bottomMargin:24}
                radius:root.group ? 10:7; color:tile.p.color || root.panel
                Image {
                    anchors.fill:parent; asynchronous:true; fillMode:Image.PreserveAspectCrop
                    sourceSize:Qt.size(480,300)
                    source:WallpaperLibrary.thumbnails[tile.thumbnailPath] || ""
                }
                Image { anchors.centerIn:parent; visible:!!tile.p.add; width:24;height:24;opacity:.7;source:(Quickshell.shellDir + "/qi")+"/assets/icons/settings-png/"+(Theme.isLight ? "light-add.png":"add.png");sourceClipRect:Qt.rect(37,36,49,48);sourceSize:Qt.size(128,128);smooth:true }
                Rectangle { anchors.fill:parent;color:"#18ffffff";visible:tile.hovered }
                LabelText {
                    anchors { left:parent.left;bottom:parent.bottom;margins:8 }
                    visible: !root.group
                    text:tile.p.video ? "▶":""
                    color:"white"; style:Text.Outline;styleColor:"#70000000"
                }
                RoundButton {
                    anchors { right:parent.right;top:parent.top;margins:4 }
                    visible:!!tile.p.path && (tile.hovered || tile.favorite || tile.activeFocus || activeFocus || hovered)
                    width:26;height:26;Accessible.name:I18n.tr("Favorites")
                    background:Rectangle{radius:13;color:tile.favorite ? Theme.accent:"#aa202024"}
                    contentItem:Image{source:(Quickshell.shellDir + "/qi")+"/island-shelf/icons/review/heart.png";fillMode:Image.PreserveAspectFit;smooth:true;mipmap:true}
                    onClicked:WallpaperSettings.favorite(tile.p.path)
                }
            }
            LabelText {
                anchors {left:parent.left;right:parent.right;bottom:parent.bottom;margins:3}
                horizontalAlignment:Text.AlignLeft;font.pixelSize:root.group ? 13:12;font.weight:tile.chosen ? Font.DemiBold:Font.Normal;text:tile.p.name
                visible:root.prefs.showNames || root.group!=="" || !!tile.p.add || (!tile.p.color && !root.photos.includes(tile.p))
            }
        }
    }
    ColumnLayout {
        anchors.fill:parent; anchors.margins:16; anchors.leftMargin:24; anchors.rightMargin:12; spacing:14
        Rectangle {
            Layout.rightMargin:root.scrollGutter;visible:root.group!=="" && !root.advanced && !!root.current && root.height>430
            Layout.fillWidth:true;implicitHeight:84;radius:14;color:root.panel
            RowLayout {
                anchors.fill:parent;anchors.margins:10;spacing:12
                CFClippingRect {
                    Layout.preferredWidth:Math.min(110,root.width*.20);Layout.fillHeight:true;radius:10;color:root.panel
                    Image {
                        anchors.fill:parent;asynchronous:true;fillMode:Image.PreserveAspectCrop
                        sourceSize:Qt.size(240,144)
                        source:root.current ? (WallpaperSettings.isVideo(root.currentPath) ? (WallpaperLibrary.thumbnails[root.currentPath] || "") : QuickLookState.urlFor(root.currentPath)) : ""
                    }
                }
                ColumnLayout {
                    Layout.fillWidth:true;spacing:4
                    LabelText {Layout.fillWidth:true;text:root.current?.name || "";font.pixelSize:15;font.weight:Font.DemiBold}
                    LabelText {
                        Layout.fillWidth:true;color:Theme.textSecondary
                        text:I18n.tr("Current wallpaper")
                    }
                }
                TahoeButton {text:I18n.tr("Options…");onClicked:{root.forwardPages=[];root.advanced=true}}
            }
        }
        RowLayout {
            Layout.rightMargin:root.scrollGutter
            visible:!root.advanced && !root.group
            spacing:14
            CFClippingRect {
                Layout.preferredWidth:Math.min(250,root.width*.32); Layout.preferredHeight:width*.625
                Layout.alignment:Qt.AlignTop;radius:8;color:root.panel
                Image {
                    anchors.fill:parent; fillMode:Image.PreserveAspectCrop;asynchronous:true;sourceSize:Qt.size(600,375)
                    source:WallpaperSettings.isVideo(root.currentPath) ? WallpaperLibrary.thumbnails[root.currentPath] || "" : root.currentPath ? QuickLookState.urlFor(root.currentPath):""
                }
            }
            ColumnLayout {
                Layout.alignment:Qt.AlignTop;Layout.fillWidth:true; spacing:9
                Rectangle {
                    Layout.fillWidth:true;implicitHeight:86;radius:12;color:root.panel
                    ColumnLayout {
                        anchors.fill:parent;anchors.leftMargin:12;anchors.rightMargin:12;spacing:0
                        RowLayout {
                            Layout.fillHeight:true
                            LabelText {Layout.fillWidth:true;text:root.title;font.weight:Font.Medium}
                            TahoeCombo {model:[I18n.tr("Desktop"),I18n.tr("Lock Screen")];currentIndex:["desktop","lockscreen"].indexOf(root.activeTarget);onActivated:i=>root.activeTarget=["desktop","lockscreen"][i]}
                        }
                        Rectangle {visible:!root.group && !root.advanced;Layout.fillWidth:true;implicitHeight:1;color:root.panel}
                        RowLayout {
                            Layout.fillHeight:true
                            TahoeCombo { Layout.fillWidth:true;model:[root.width<590 ? I18n.tr("All"):I18n.tr("All Displays")].concat(Quickshell.screens.map(s=>s.name));onActivated:i=>root.display=i ? model[i]:"" }
                            TahoeCombo {model:["Fill","Fit","Stretch","Center"].map(v=>I18n.tr(v));currentIndex:["fill","fit","stretch","center"].indexOf(root.prefs.fit);onActivated:i=>root.prefs.fit=["fill","fit","stretch","center"][i]}
                        }
                    }
                }
                RowLayout {
                    Layout.alignment:Qt.AlignRight
                    TahoeButton {text:I18n.tr("Options…");onClicked:{root.forwardPages=[];root.advanced=true}}
                }
            }
        }
        Rectangle {visible:!root.group && !root.advanced;Layout.fillWidth:true;Layout.rightMargin:root.scrollGutter;implicitHeight:1;color:root.panel}
        Item {
            id: rowsPane
            visible:!root.group && !root.advanced
            Layout.fillWidth:true;Layout.fillHeight:true
            ListView {
                id:rows
                anchors.fill:parent;anchors.rightMargin:root.scrollGutter
                clip:true;spacing:21
                model:root.collections
                ScrollBar.vertical:GalleryBar { id: rowsBar; parent: rowsPane }
                delegate:Column {
                    id:section
                    required property var modelData
                    width:rows.width;spacing:8
                    RowLayout {
                        x:3;width:parent.width-6
                        LabelText {Layout.fillWidth:true;font.pixelSize:14;font.weight:Font.DemiBold;text:section.modelData.title}
                        AbstractButton {
                            id:all
                            visible:section.modelData.id!=="photos" || section.modelData.items.length>1
                            contentItem:LabelText {color:all.hovered || all.activeFocus ? Theme.accent:Theme.textSecondary;font.pixelSize:12;text:root.loading && !section.modelData.items.length ? I18n.tr("Loading wallpapers…"):I18n.tr("Show All")+" ("+(section.modelData.items.length-(section.modelData.id==="photos" ? 1:0))+")"}
                            activeFocusOnTab:true;Accessible.name:contentItem.text;onClicked:root.browse(section.modelData.id)
                        }
                    }
                    ListView {
                        id:strip
                        readonly property int columns:Math.max(1,Math.floor((width+8)/148))
                        readonly property real tileWidth:(width-8*(columns-1))/columns
                        width:parent.width; spacing:8
                        height:count ? tileWidth*.625+32:0
                        orientation:ListView.Horizontal;clip:true;model:section.modelData.items
                        boundsBehavior:Flickable.StopAtBounds
                        ScrollBar.horizontal:Settings.SettingsScrollBar {orientation:Qt.Horizontal;sidebar:true}
                        WheelHandler {
                            acceptedDevices:PointerDevice.Mouse
                            onWheel:event=>{
                                const horizontal=event.angleDelta.x || (event.modifiers & Qt.ShiftModifier ? event.angleDelta.y:0)
                                if (horizontal) strip.contentX=Math.max(0,Math.min(strip.contentWidth-strip.width,strip.contentX-horizontal))
                                else rows.contentY=Math.max(rows.originY,Math.min(rows.originY+rows.contentHeight-rows.height,rows.contentY-event.angleDelta.y))
                                event.accepted=true
                            }
                        }
                        delegate:Tile {width:strip.tileWidth;height:strip.height-5}
                    }
                }
            }
        }
        ColumnLayout {
            visible:!!root.group && !root.advanced
            Layout.fillWidth:true;Layout.fillHeight:true
            spacing:12
            RowLayout {
                Layout.rightMargin:root.scrollGutter;Layout.fillWidth:true;spacing:8
                TahoeField {
                    id:search;Layout.fillWidth:true;Layout.minimumWidth:70
                    placeholderText:I18n.tr("Search wallpapers")
                    onTextChanged:{root.query=text;gallery.positionViewAtBeginning()}
                }
                TahoeCombo {
                    id:sort
                    model:[I18n.tr("Name"),I18n.tr("Newest")]
                    onActivated:i=>{currentIndex=i;root.refilter()}
                }
            }
            Item {
                id: galleryPane
                Layout.fillWidth:true;Layout.fillHeight:true
                GridView {
                    id:gallery
                    anchors.fill:parent;anchors.rightMargin:root.scrollGutter
                    clip:true
                    model:root.group ? root.shown:[]
                    boundsBehavior:Flickable.StopAtBounds
                    cellWidth:width/Math.max(2,Math.round(width/Math.max(185,root.prefs.thumbnailSize)));cellHeight:cellWidth*.58+42
                    delegate:Tile {width:gallery.cellWidth;height:gallery.cellHeight-9}
                    ScrollBar.vertical:GalleryBar { id: gridBar; parent: galleryPane }
                    LabelText {anchors.centerIn:parent;visible:!gallery.count;text:root.loading ? I18n.tr("Loading wallpapers…"):I18n.tr("No wallpapers found")}
                }
            }
            Rectangle {Layout.fillWidth:true;implicitHeight:1;color:root.panel}
            RowLayout {
                Layout.rightMargin:root.scrollGutter;Layout.fillWidth:true;spacing:8
                TahoeButton {text:I18n.tr("Add Folder…");onClicked:folder.open()}
                TahoeButton {text:I18n.tr("Refresh");onClicked:root.refresh()}
                Item {Layout.fillWidth:true}
                LabelText {visible:root.width>510;text:String(gallery.count)+" "+(gallery.count===1 ? I18n.tr("item") : I18n.tr("items"));color:Theme.textSecondary}
            }
        }
        ScrollView{id:optionsScroll;ScrollBar.horizontal.policy:ScrollBar.AlwaysOff;ScrollBar.vertical:GalleryBar{parent:optionsScroll} visible:root.advanced;Layout.fillWidth:true;Layout.fillHeight:true;clip:true
   padding:0
   background:Item{}
   ColumnLayout{width:Math.max(0,optionsScroll.availableWidth-root.scrollGutter);spacing:16
    ContentSection {
        title:I18n.tr("Folders & displays")
        Flow {
            Layout.fillWidth:true;spacing:8
            TahoeButton{text:I18n.tr("Add Folder…");onClicked:folder.open()}
            TahoeButton{text:I18n.tr("Refresh");onClicked:root.refresh()}
        }
    Repeater{model:root.prefs.folders;delegate:RowLayout{id:photoFolder;required property string modelData;Text{font.family:'SF Pro Text';font.pixelSize:13;text:photoFolder.modelData;elide:Text.ElideMiddle;color:Theme.textSecondary;Layout.fillWidth:true}TahoeButton{text:I18n.tr('Remove');onClicked:WallpaperSettings.removeFolder(photoFolder.modelData)}}}
    }
    ContentSection {
        title:I18n.tr("Appearance")
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Picture position');color:Theme.textPrimary;Layout.fillWidth:true}TahoeCombo{model:['Fill','Fit','Stretch','Center'];currentIndex:['fill','fit','stretch','center'].indexOf(root.prefs.fit);onActivated:i=>root.prefs.fit=['fill','fit','stretch','center'][i]}}
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Transition');color:Theme.textPrimary;Layout.fillWidth:true}TahoeCombo{model:['Instant','Fast','Smooth'];currentIndex:root.prefs.transitionMs===0 ? 0:root.prefs.transitionMs<400 ? 1:2;onActivated:i=>root.prefs.transitionMs=[0,350,700][i]}}
    ColorSetting{label:I18n.tr('Background Color');value:root.prefs.backgroundColor;onPicked:value=>root.prefs.backgroundColor=String(value)}
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Dim');color:Theme.textPrimary;Layout.fillWidth:true}TahoeSlider{Layout.preferredWidth:150;from:0;to:.8;value:root.prefs.dim;onMoved:root.prefs.dim=value}}
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Thumbnail size');color:Theme.textPrimary;Layout.fillWidth:true}TahoeSlider{Layout.preferredWidth:150;from:120;to:260;value:root.prefs.thumbnailSize;onMoved:root.prefs.thumbnailSize=Math.round(value)}}
    ConfigSwitch{text:I18n.tr('Show filenames');checked:root.prefs.showNames;onToggled:v=>root.prefs.showNames=v}
    }
    ContentSection { title:I18n.tr("Animated wallpaper performance")
    ConfigSwitch{text:I18n.tr('Play animated wallpapers');checked:root.prefs.videoEnabled;onToggled:v=>root.prefs.videoEnabled=v}
    ConfigSwitch{text:I18n.tr('Pause videos on battery');checked:root.prefs.videoPauseBattery;onToggled:v=>root.prefs.videoPauseBattery=v}
    }
    ShelfButton{Layout.alignment:Qt.AlignRight;text:I18n.tr('Restore playback defaults');onClicked:{root.prefs.videoEnabled=true;root.prefs.videoPauseBattery=false}}
   }
  }
    }
}
