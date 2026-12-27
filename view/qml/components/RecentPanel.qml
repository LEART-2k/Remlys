import "../styles"
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl as Impl

Item {
    id: panel
    Theme { id: appTheme }
    property var editor
    property string family
    property bool compact
    property var chosen: ({})
    readonly property var items: editor ? editor.records.slice().sort((a,b)=>(b.recentAt||0)-(a.recentAt||0) || a.uid.localeCompare(b.uid)) : []
    readonly property real labelOpacity: Math.max(0,Math.min(1,(width-188)/52))
    readonly property bool wide: labelOpacity>0
    onWideChanged: if (!wide) menu.close()

    function change(entry, fields) {
        editor.patch(entry,fields)
    }
    function pin(entry) {
        change(entry,{pinned:!entry.pinned,hiddenRecent:false})
    }
    function showActions(button,entry) {
        chosen=entry
        let p=button.mapToItem(menu.parent,0,button.height)
        menu.x=Math.max(6,Math.min(p.x,menu.parent.width-menu.width-8))
        menu.y=Math.max(6,Math.min(p.y+3,menu.parent.height-menu.height-8))
        menu.open()
    }
    function run(action) {
        let item=chosen
        menu.close()
        switch(action) {
        case "pin": pin(item); break
        case "star": change(item,{important:!item.important,hiddenRecent:false}); break
        case "edit": editor.start(item);break
        case "rename": nameField.text=item.title; rename.open(); nameField.forceActiveFocus(); nameField.selectAll(); break
        case "copy":
            editor.duplicate(item)
            break
        case "bell": editor.start({kind:2,title:item.title,parentUid:item.uid,date:item.nextDate||item.date,begin:item.begin,repeatIndex:item.repeatIndex}); break
        case "hide": change(item,{hiddenRecent:true});break
        case "trash": if(Prefs.data.confirmDelete) deletion.open(); else editor.moveToTrash(item.uid);break
        }
    }
    component Action: Button {
        id: act
        property string glyph: ""
        property color ink: Prefs.ink
        hoverEnabled:true
        font.family:panel.family
        font.pixelSize: Prefs.px(14)
        palette.buttonText:ink
        icon.source:glyph ? "../assets/editorIcons/"+glyph+ (glyph==="pin"||glyph==="bell"?".png":".svg") : ""
        icon.width:17;icon.height:17;icon.color:ink
        spacing:10
        background:Rectangle {
            radius:8
            color:act.visualFocus?Prefs.soft:"transparent"
            HoverPlate {control:act}
        }
    }
    signal searchRequested()
    property bool searchActive: false
    ItemDelegate {
        id: sidebarSearch
        objectName: "sidebarSearch"
        x: 12
        y: 0
        width: panel.width - 24
        height: 44
        text: "Поиск"
        onClicked: panel.searchRequested()
        font.family: panel.family
        font.pixelSize: Prefs.px(14)
        font.weight: Font.Medium
        icon.source: "../assets/icons/search.svg"
        icon.width: 19
        icon.height: 19
        icon.color: Prefs.ink
        palette.text: Prefs.ink
        padding:0
        contentItem:RailLabel {control:sidebarSearch}
        hoverEnabled: true
        Text {
            opacity:panel.labelOpacity;visible:panel.wide
            anchors.right: parent.right
            anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            text: Prefs.searchKey.replace("+"," + ")
            font.family: panel.family
            font.pixelSize: 11
            color: Prefs.muted
        }
        background:Rectangle {
            radius:22
            color:"transparent"
            border.color:sidebarSearch.visualFocus?Prefs.focus:"transparent"
            Facet {anchors.fill:parent;glass:Prefs.liquid;button:sidebarSearch;selected:panel.searchActive}
        }
    }
    Rectangle {
        objectName: "searchSideHint"
        visible: sidebarSearch.hovered && panel.compact && panel.width<=68 && !panel.searchActive
        x: panel.width + 8
        y: sidebarSearch.y + (sidebarSearch.height-height)/2
        height: 30
        width: hint.implicitWidth + 24
        z: 8
        radius: 15
        color: "#27272b"
        border.color: Prefs.dark ? Prefs.line : "transparent"
        Text {
            id: hint
            anchors.centerIn: parent
            text: sidebarSearch.text
            color: "white"
            font.family: panel.family
            font.pixelSize: Prefs.px(13)
        }
    }
    Rectangle {x:22;y:56;width:parent.width-44;height:1;color:Prefs.line;visible:panel.wide;opacity:panel.labelOpacity}
    Flickable {
        id: viewport
        visible:panel.wide;opacity:panel.labelOpacity;enabled:!panel.compact
        y:65;width:Math.min(240,parent.width);clip:true;height:Math.max(0,parent.height-y)
        contentHeight:groups.height;boundsBehavior:Flickable.StopAtBounds
        ScrollBar.vertical:ScrollBar {width:5}
        Column {
            id:groups
            width:240
            Repeater {
                model:3
                delegate:Column {
                    id:group
                    required property int index
                    property bool expanded:true
                    readonly property var rows:panel.items.filter(r=>index===0 ? r.important : index===1 ? r.pinned : !r.important && !r.pinned && !r.hiddenRecent)
                    visible:rows.length>0
                    width:groups.width
                    Action {
                        objectName:"group"+group.index
                        x:12;width:parent.width-24;height:39
                        onClicked:group.expanded=!group.expanded
                        Accessible.name:caption.text
                        contentItem:Row {
                            spacing:7
                            Image {
                                visible:group.index<2
                                anchors.verticalCenter:parent.verticalCenter
                                width:16;height:16
                                source:group.index===0?"../assets/editorIcons/star.svg":"../assets/editorIcons/pin.png"
                            }
                            Text {
                                id:caption
                                anchors.verticalCenter:parent.verticalCenter
                                text:["Важное","Закреплённые","Недавние"][group.index]
                                color:Prefs.muted;font.family:panel.family;font.pixelSize: Prefs.px(13);font.weight:Font.DemiBold
                            }
                            Image {
                                anchors.verticalCenter:parent.verticalCenter
                                source:"../assets/editorIcons/down.svg";width:14;height:14
                                rotation:group.expanded?0:-90
                                Behavior on rotation {NumberAnimation{duration: Prefs.ms(150)}}
                            }
                        }
                    }
                    Item {
                        width:parent.width
                        height:group.expanded?group.rows.length*38+6:0
                        clip:true;enabled:group.expanded
                        Behavior on height {NumberAnimation{duration: Prefs.ms(170);easing.type:Easing.OutCubic}}
                        Repeater {
                            model:group.rows
                            delegate:Rectangle {
                                id:line
                                required property int index
                                required property var modelData
                                objectName:"recent_"+group.index+"_"+modelData.uid
                                x:12;y:index*38;width:parent.width-24;height:36;radius:9
                                readonly property bool reveal: hover.hovered || openButton.visualFocus || pinBtn.visualFocus || dots.visualFocus || (menu.visible && panel.chosen.uid===modelData.uid)
                                color:"transparent"
                                border.color:openButton.visualFocus?Prefs.focus:"transparent"
                                HoverPlate {
                                    control:openButton
                                    inside:hover.hovered && !pinBtn.hovered && !dots.hovered
                                    opacity:Prefs.dark ? .64 : .46
                                }
                                HoverHandler {id:hover}
                                Button {
                                    id:openButton
                                    anchors.fill:parent
                                    background:Item {}
                                    Accessible.name:line.modelData.title
                                    onClicked:panel.editor.openEntry(line.modelData)
                                    contentItem:Text {
                                        text:line.modelData.title;textFormat:Text.PlainText
                                        verticalAlignment:Text.AlignVCenter
                                        leftPadding:5;rightPadding:line.reveal?56:0
                                        font.family:panel.family;font.pixelSize: Prefs.px(13)
                                        elide:Text.ElideRight;color:Prefs.ink
                                    }
                                }
                                Row {
                                    anchors.right:parent.right;anchors.rightMargin:4;anchors.verticalCenter:parent.verticalCenter
                                    opacity:line.reveal?1:0
                                    visible:opacity>0
                                    Behavior on opacity { NumberAnimation {duration: Prefs.ms(95)} }
                                    Action {
                                        id:pinBtn
                                        objectName:"pin_"+group.index+"_"+line.modelData.uid
                                        width:28;height:28;padding:5;glyph:"pin"
                                        ink:line.modelData.pinned?Prefs.focus:Prefs.ink
                                        Accessible.name:line.modelData.pinned?"Открепить":"Закрепить"
                                        onClicked:panel.pin(line.modelData)
                                    }
                                    Action {
                                        id:dots
                                        objectName:"more_"+group.index+"_"+line.modelData.uid
                                        width:28;height:28;padding:5;glyph:"dots";Accessible.name:"Другие действия"
                                        ToolTip {
                                            objectName: "dotsTip"
                                            visible: dots.hovered && !dots.down && !menu.visible && panel.visible && panel.wide
                                            delay: 370
                                            x: Math.round((dots.width-width)/2)
                                            y: -height-6
                                            padding: 7
                                            horizontalPadding: 11
                                            text: "Другие действия"
                                            contentItem: Text {
                                                text: "Другие действия"
                                                color: "white"
                                                font.family: panel.family
                                                font.pixelSize: Prefs.px(13)
                                            }
                                            background: Rectangle { radius: 8; color: "#eb25252b" }
                                        }
                                        onClicked:panel.showActions(dots,line.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Popup {
        id:menu
        objectName:"recentMenu"
        parent:Overlay.overlay
        width:240;padding:8;focus:true;modal:true;dim:false
        closePolicy:Popup.CloseOnEscape|Popup.CloseOnPressOutside
        transformOrigin:Item.TopLeft
        enter:Transition {
            NumberAnimation {property:"opacity";from:0;to:1;duration: Prefs.ms(120)}
            NumberAnimation {property:"scale";from:0.93;to:1;duration: Prefs.ms(165);easing.type:Easing.OutCubic}
        }
        exit:Transition {NumberAnimation {property:"opacity";to:0;duration: Prefs.ms(75)}}
        background:Glass { 

            color:Prefs.card
            radius:15;border.color:Prefs.line
            Repeater {
                model:10
                Rectangle {z:-1;anchors.centerIn:parent;anchors.verticalCenterOffset:4;width:parent.width+index*2;height:parent.height+index*2;radius:15+index;color:"#0313132c"}
            }
        }
        contentItem:Column {
            Repeater {
                model:["pin","star","-","edit","rename","copy","bell","-","hide","trash"]
                delegate:Item {
                    id:slot
                    required property string modelData
                    width:224
                    height:modelData==="-"?10:(modelData==="bell" && panel.chosen.kind===2)||(modelData==="hide"&&(panel.chosen.important||panel.chosen.pinned))?0:37
                    visible:height>0
                    Rectangle {visible:slot.modelData==="-";anchors.centerIn:parent;width:202;height:1;color:Prefs.line}
                    Action {
                        objectName:"action_"+slot.modelData
                        visible:slot.modelData!=="-";anchors.fill:parent
                        glyph:visible?(slot.modelData==="rename"?"file":slot.modelData):""
                        ink:slot.modelData==="trash"?(Prefs.dark?"#ff939c":"#b02c37"):Prefs.ink
                        text:({"pin":panel.chosen.pinned?"Открепить":"Закрепить","star":panel.chosen.important?"Снять отметку «Важно»":"Отметить важным","edit":"Редактировать","rename":"Переименовать","copy":"Создать копию","bell":"Добавить напоминание","hide":"Убрать из недавних","trash":"Удалить"})[slot.modelData]||""
                        contentItem:Row {
                            spacing:10
                            Impl.IconImage {width:17;height:17;color:slot.modelData==="star"?(Prefs.dark?"#ffcc58":"#966200"):parent.parent.ink;source:parent.parent.icon.source;anchors.verticalCenter:parent.verticalCenter}
                            Text {text:parent.parent.text;font:parent.parent.font;color:parent.parent.ink;anchors.verticalCenter:parent.verticalCenter}
                        }
                        onClicked:panel.run(slot.modelData)
                    }
                }
            }
        }
    }
    RemlysDialog {
        id:rename
        parent:Overlay.overlay;anchors.centerIn:parent;modal:true;focus:true
        title:"Переименовать";width:340
        contentItem:TextField {id:nameField;objectName:"recentName";onAccepted:if(text.trim()) rename.accept()}
        acceptLabel:"Сохранить"; acceptName:"renameSave";allowed:!!nameField.text.trim()
        onAccepted:panel.change(panel.chosen,{title:nameField.text.trim(),recentAt:Date.now()})
    }
    RemlysDialog {
        id:deletion
        parent:Overlay.overlay;anchors.centerIn:parent;modal:true;focus:true
        title:"Удалить запись?"
        contentItem:Label {text:panel.chosen.title||"";textFormat:Text.PlainText;wrapMode:Text.Wrap;maximumLineCount:3;elide:Text.ElideRight}
        acceptLabel:"Удалить"; acceptName:"confirmTrash";danger:true
        onAccepted:panel.editor.moveToTrash(panel.chosen.uid)
    }
}
