import QtQuick
import QtQuick.Controls.Basic
import "../styles"
import "../components"
import "../editor"

Item {
    id:page
    objectName:"noteView"
    required property var editor
    readonly property var note:editor?.reading || ({})
    readonly property int pad:width<680?17:40
    function back(){editor.nav.currentIndex=editor.previousPage}
    function reload(){
        if(!visible)return
        body.text=note.html?photos.prepare(note.html):(note.plain||"")
        photos.reset(note.loosePhotos)
        scroll.contentY=0
        sketch.requestPaint()
    }
    onNoteChanged:Qt.callLater(reload)
    onVisibleChanged:if(visible)Qt.callLater(reload);else body.deselect()
    Button {
        id:go;objectName:"noteBack";x:page.pad;y:22;height:39
        text:"‹  Назад";horizontalPadding:12;palette.buttonText:Prefs.ink
        font.family:Prefs.body;font.pixelSize:Prefs.px(15)
        background:Glass { 
radius:10;color:Prefs.card;hot:go.hovered;pushed:go.down;border.color:Prefs.line}
        onClicked:page.back()
    }
    NoteActions {
        anchors.right:parent.right;anchors.rightMargin:page.pad;y:22
        entry:page.note;editor:page.editor;expanded:true
    }
    Rectangle {x:page.pad;y:81;width:parent.width-2*x;height:1;color:Prefs.line}
    Flickable {
        id:scroll
        anchors.fill:parent;anchors.topMargin:84;anchors.bottomMargin:12
        anchors.leftMargin:page.pad;anchors.rightMargin:page.pad
        contentWidth:width;contentHeight:article.height;clip:true
        boundsBehavior:Flickable.StopAtBounds
        ScrollBar.vertical:ScrollBar {}
        Column {
            id:article;width:scroll.width-12;topPadding:22;bottomPadding:28;spacing:16
            Text {
                objectName:"readerTitle";text:page.note.title||"";width:parent.width
                textFormat:Text.PlainText;wrapMode:Text.Wrap;color:Prefs.ink
                font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(32)
            }
            Text {
                objectName:"readDetails"
                width:parent.width;wrapMode:Text.Wrap;textFormat:Text.PlainText
                text: {
                    const n=page.note
                    if(!n.kind)return n.stamp||""
                    const rows=[n.kind===1?"Событие":n.done?"Выполненное напоминание":"Напоминание",
                                (n.date||"")+"   "+(n.allDay?"Весь день":(n.begin||"")+(n.finish?" – "+n.finish:""))]
                    if(n.location)rows.push("Место · "+n.location)
                    if(n.repeatIndex)rows.push(["","Ежедневно","По будням","Еженедельно","Пн и Ср","Ежемесячно"][n.repeatIndex])
                    if(n.alarmIndex)rows.push("Уведомление · "+["","В момент начала","За 5 минут","За 15 минут","За 30 минут","За час","За день"][n.alarmIndex])
                    return rows.join("  ·  ")
                }
                visible:!!text
                font.family:Prefs.body;font.pixelSize:Prefs.px(13);color:Prefs.muted
            }
            Item {
                id:paper;width:parent.width
                height:Math.max(body.height,photos.photoBottom)
                TextEdit {
                    id:body;objectName:"readerBody"
                    z:1;width:parent.width;readOnly:true;selectByMouse:true
                    font.family:Prefs.body;font.pixelSize:Prefs.data.textSize
                    textFormat:TextEdit.RichText;wrapMode:TextEdit.Wrap;color:Prefs.ink
                    selectionColor:"#d6ceff";selectedTextColor:"#1f1f22"
                }
                PhotoLayer {
                    id:photos;field:body;viewport:scroll;readOnly:true;playing:page.visible
                }
            }
            Canvas {
                id:sketch;visible:!!page.note.drawing?.strokes?.length
                width:Math.min(parent.width,page.note.drawing?.width||340)
                height:width*0.55
                onWidthChanged:requestPaint()
                onVisibleChanged:if(visible)requestPaint()
                onPaint:{
                    const c=getContext("2d")
                    c.fillStyle="#faf9fe";c.fillRect(0,0,width,height)
                    c.lineCap="round";c.lineJoin="round";c.lineWidth=width/150
                    for(let s of (page.note.drawing?.strokes||[])){
                        let a=s.points
                        c.strokeStyle=s.color;c.beginPath();c.moveTo(a[0]*width,a[1]*height)
                        c.lineTo(a[0]*width+0.01,a[1]*height)
                        for(let i=2;i<a.length;i+=2)c.lineTo(a[i]*width,a[i+1]*height)
                        c.stroke()
                    }
                }
            }
            Repeater {
                model:page.note.files||[]
                Rectangle {
                    required property string modelData
                    height:46;width:parent.width;radius:10;color:Prefs.panel;border.color:Prefs.line
                    ToolButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "↓"
                        Accessible.name: "Сохранить вложение"
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                        onClicked: page.editor.saveAttachment(parent.modelData)
                    }
                    Text {anchors.fill:parent;anchors.margins:12;anchors.rightMargin:52;textFormat:Text.PlainText;elide:Text.ElideMiddle;color:Prefs.ink;text:decodeURIComponent(parent.modelData.split("/").pop())}
                }
            }
        }
    }
}
