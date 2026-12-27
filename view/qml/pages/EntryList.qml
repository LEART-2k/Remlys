import "../components"
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl as Impl
import "../styles"

Item {
    id: view
    property var editor
    property int section
    property string query
    property string family
    property int tab: 0
    readonly property int count: list.count
    readonly property var matches: editor ? editor.records.filter(r => r.kind === section &&
        (r.title+" "+r.plain).toLowerCase().includes(query.trim().toLowerCase())) : []
    readonly property var groups: [matches, matches.filter(r=>r.pinned), matches.filter(r=>r.important)]
    readonly property var filtered: groups[tab]
    onTabChanged: list.positionViewAtBeginning()
    onQueryChanged: list.positionViewAtBeginning()
    SlidingTabs {
        x:40;width:parent.width-126
        labels:["Все","Закреплённые","Важное"];current:view.tab;prefix:"notesFilter"
        onPicked:value=>view.tab=value
    }
    Button {
        id: exportNotes
        objectName: "exportNotes"
        anchors.right: parent.right
        anchors.rightMargin: 40
        width:38
        height:36
        text:"Экспорт списка заметок"
        enabled:view.editor && view.editor.records.some(r=>r.kind===0)
        opacity:enabled?1:.4
        display:AbstractButton.IconOnly
        icon.source:"../assets/editorIcons/export.svg"
        icon.width:19
        icon.height:19
        icon.color:Prefs.ink
        hoverEnabled:true
        Hint { text:exportNotes.text }
        background:Glass { festive:true;
            radius:10
            color:Prefs.card
            hot:exportNotes.hovered
            pushed:exportNotes.down
            border.color:exportNotes.visualFocus?Prefs.focus:Prefs.line
        }
        onClicked:view.editor.exportRecord({title:"Заметки",section:0,entries:view.editor.records.filter(r=>r.kind===0),filtered:list.model})
    }
    Column {
        id:winterNotes
        visible: Prefs.winter && Prefs.data.mascot && !list.count && !view.query.trim() && view.tab===0 && list.height>=168
        anchors.centerIn:list
        width:list.width
        spacing:12
        AnimatedImage {
            objectName:"emptyNotesCat"
            anchors.horizontalCenter:parent.horizontalCenter
            width:126;height:115
            source:visible ? "../assets/gifs/winter/read.gif" : ""
            playing:visible && Prefs.data.animations
            fillMode:Image.PreserveAspectFit
        }
        Text {
            text:"Здесь появятся ваши заметки"
            width:parent.width;horizontalAlignment:Text.AlignHCenter
            font.family:view.family;font.pixelSize:Prefs.px(16)
            color:Prefs.ink;wrapMode:Text.WordWrap
        }
    }
    ListView {
        id: list
        anchors.fill: parent
        anchors.topMargin: 52
        anchors.leftMargin: Prefs.liquid?30:40
        topMargin:Prefs.liquid?8:0
        anchors.rightMargin: Prefs.liquid?30:40
        clip: true
        spacing: 12
        bottomMargin: 24
        model: Prefs.data.sortMode ? view.filtered.slice().sort((a,b)=>a.title.localeCompare(b.title))
             : view.filtered.filter(r=>r.pinned).concat(view.filtered.filter(r=>!r.pinned))
        ScrollBar.vertical: ScrollBar {}
        Text {
            visible: !list.count && !winterNotes.visible
            x: 40; y: 16
            font.family: view.family
            color: Prefs.muted
            text: view.query.trim() ? "По запросу ничего не найдено" :
                  ["Здесь появятся ваши заметки","Пока нет закреплённых заметок","Пока нет важных заметок"][view.tab]
        }
        delegate: ItemDelegate {
            id: card
            required property int index
            required property var modelData
            objectName: "noteCard"+modelData.uid
            width: list.width-(Prefs.liquid?20:0)
            anchors.horizontalCenter:parent.horizontalCenter
            height: Math.max(100,Prefs.px(96))
            hoverEnabled: true
            Accessible.name: modelData.title
            readonly property color tint: modelData.tint || Prefs.accent
            onClicked: view.editor.openEntry(modelData)
            background:Glass { festive:true;trimAllowed:Prefs.data.noteFrost;trimVariant:card.index;sheen:.82;pushed:card.down

                radius: Prefs.liquid ? 22 : 15
                color:Prefs.glass;hot:card.hovered
                border.color: card.visualFocus ? Prefs.focus : Prefs.line
                Behavior on border.color {ColorAnimation {duration:Prefs.ms(125)}}
            }
            Rectangle {
                id: tile
                x: 20; width: 44; height: 44; radius: 13
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.tint(Prefs.surface,Qt.rgba(card.tint.r,card.tint.g,card.tint.b,Prefs.dark?0.24:0.19))
                Impl.IconImage {
                    anchors.centerIn: parent
                    source: "../assets/icons/notes.svg"
                    sourceSize: Qt.size(22,22)
                    color: Prefs.dark ? Qt.lighter(card.tint,1.3) : Qt.darker(card.tint,1.65)
                }
            }
            Row {
                id: status
                anchors.right: parent.right
                anchors.rightMargin: 18
                y:14
                Rectangle {
                    width: stamp.width+22; height:28; radius:14
                    color: Prefs.panel
                    border.color: Prefs.line
                    Text {
                        id: stamp
                        anchors.centerIn: parent
                        font.family: view.family
                        font.pixelSize: Prefs.px(12)
                        color: Prefs.muted
                        text: card.modelData.stamp || card.modelData.date || ""
                    }
                }
            }
            NoteActions {
                id:quick
                anchors.right:parent.right;anchors.rightMargin:17
                anchors.bottom:parent.bottom;anchors.bottomMargin:13
                editor:view.editor;entry:card.modelData
            }
            Column {
                x: tile.x+tile.width+18
                width: Math.max(0,Math.min(status.x,quick.x)-x-12)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Text {
                    text: card.modelData.title
                    font.family: Prefs.title; font.bold: true
                    font.pixelSize: Prefs.px(19)
                    width: parent.width; elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: Prefs.ink
                }
                Text {
                    text: card.modelData.plain.replace(/\s+/g," ").trim() || ((card.modelData.fileCount || card.modelData.hasPhotos) ? "Есть вложения" : card.modelData.hasDrawing ? "Рисунок" : "")
                    visible: text.length>0
                    font.family: view.family; font.pixelSize: Prefs.px(14)
                    width: parent.width; elide: Text.ElideRight
                    textFormat: Text.PlainText; color: Prefs.muted
                }
            }
        }
    }
}
