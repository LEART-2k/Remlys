import QtQuick
import QtQuick.Controls.Basic
import "../styles"
import "../components"

Item {
    id:pad
    objectName:readOnly?"readerDrawing":"drawing"
    required property var photos
    required property bool readOnly
    property var strokes:[]
    signal strokeFinished()
    property bool expanded:false
    property bool moveMode:false
    property string ink:"#292734"
    property real preferred:340
    property real px:0
    property real py:0
    property string side:"free"
    readonly property bool floating:side==="left" || side==="right"
    readonly property bool behind:side==="behind"
    readonly property bool night:Prefs.dark
    onNightChanged:canvas.requestPaint()
    readonly property real available:Math.max(1,photos.width)
    readonly property real sketchEnd:expanded?y+height:0
    readonly property real header:readOnly?0:38
    readonly property real targetWidth:Math.min(preferred,available)
    readonly property var sides:["left","right","center","free","behind","trash"]
    visible:expanded
    enabled:!readOnly
    width:targetWidth
    height:header+Math.round((width-12)*.55)+12
    x:side==="right"?available-width:side==="left"?0:side==="center"?(available-width)/2:Math.min(available-width,Math.max(0,px))
    y:floating && photos.marker ? photos.marker.y:py
    z:behind?.6:5

    function colorFor(value){
        if(!night)return value
        return ({"#292734":"#f2f1fc","#7660cf":"#af97ff","#d45962":"#ff8b95","#218571":"#57d6bb"})[value]||value
    }
    function restore(data,legacy){
        menu.close()
        strokes=data?.strokes?.slice()||[]
        preferred=data?.width||340
        side=data?.side||"free"
        px=data?.x??legacy?.x??0
        py=data?.y??(Math.max(photos.field.height,photos.photoBottom)+14+(legacy?.y||0))
        expanded=strokes.length>0
        ink="#292734"
        moveMode=behind
        if(expanded && floating)reserve(data.pos||0)
        canvas.requestPaint()
    }
    function exportData(){
        return strokes.length?{width:preferred,strokes:strokes.slice(),side:side,x:px,y:py,pos:photos.marker?.pos??0}:null
    }
    function reserve(pos){
        photos.field.insert(Math.min(photos.field.length,Math.max(0,pos)),photos.tag({url:"remlys:sketch",side:side,w:width,h:height}))
        photos.refresh()
    }
    function detach(){
        photos.refresh()
        if(photos.marker)photos.erase(photos.marker)
    }
    function place(next){
        if(next==="trash"){
            detach();strokes=[];expanded=false;side="free";preferred=340;px=0;py=0;moveMode=false
            canvas.requestPaint()
            return
        }
        const ox=x,oy=y,pos=photos.marker?.pos??0
        detach()
        px=ox;py=oy;side=next
        if(floating)reserve(pos)
        moveMode=behind
    }
    function toggle(){
        if(expanded){
            py=y
            if(floating){px=x;detach();side="free"}
            expanded=false
        }else{
            if(!strokes.length)py=Math.max(photos.field.height,photos.photoBottom)+14
            expanded=true
            canvas.requestPaint()
        }
    }
    onAvailableChanged:Qt.callLater(reflow)
    function reflow(){
        if(!expanded || !floating || !photos.marker || resize.pressed)return
        if(Math.abs(photos.marker.w-width)>.5 || Math.abs(photos.marker.h-height)>.5){
            const pos=photos.marker.pos
            detach();reserve(pos)
        }
    }
    Rectangle {
        anchors.fill:parent;radius:12
        color:pad.behind?"transparent":Prefs.card
        border.color:pad.behind?"transparent":Prefs.line
    }
    Canvas {
        id:canvas
        objectName:"sketchSurface"
        x:6;y:pad.header+6;width:Math.max(1,pad.width-12);height:Math.round(width*.55)
        opacity:pad.behind?.38:1
        property color paper:pad.behind?"transparent":Prefs.dark?Qt.darker(Prefs.panel,1.13):"#faf9fe"
        onPaperChanged:requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onPaint:{
            const c=getContext("2d")
            c.clearRect(0,0,width,height)
            c.fillStyle=paper;c.fillRect(0,0,width,height)
            c.lineCap="round";c.lineJoin="round";c.lineWidth=width/150
            for(const s of pad.strokes){
                const a=s.points
                c.strokeStyle=pad.colorFor(s.color)
                c.beginPath();c.moveTo(a[0]*width,a[1]*height)
                c.lineTo(a[0]*width+.01,a[1]*height)
                for(let i=2;i<a.length;i+=2)c.lineTo(a[i]*width,a[i+1]*height)
                c.stroke()
            }
        }
        MouseArea {
            anchors.fill:parent
            enabled:!pad.moveMode && !pad.behind
            preventStealing:true;cursorShape:Qt.CrossCursor
            acceptedButtons:Qt.LeftButton|Qt.RightButton
            onPressed:m=>{
                if(m.button===Qt.RightButton){menu.toggle();return}
                pad.strokes=pad.strokes.concat([{color:pad.ink,points:[m.x/width,m.y/height]}])
                canvas.requestPaint()
            }
            onReleased: pad.strokeFinished()
            onCanceled: pad.strokeFinished()
            onPositionChanged:m=>{
                if(!(pressedButtons&Qt.LeftButton)||!pad.strokes.length)return
                pad.strokes[pad.strokes.length-1].points.push(Math.min(1,Math.max(0,m.x/width)),Math.min(1,Math.max(0,m.y/height)))
                canvas.requestPaint()
            }
        }
    }
    // A background drawing leaves the text selectable. Only the handle floats above it.
    Item {
        id:tools
        parent:pad.parent
        visible:pad.expanded && !pad.readOnly
        x:pad.x;y:pad.y;z:7;width:pad.width;height:pad.height
        enabled:visible
        HoverHandler {id:overDrawing}
        readonly property bool showTools:!pad.behind || overDrawing.hovered || drag.pressed || resize.pressed || menu.visible
        Rectangle {
            visible:pad.behind && tools.showTools
            width:84;height:34;radius:10;color:Prefs.card;border.color:Prefs.line
        }
        MouseArea {
            id:drag
            visible:tools.showTools
            objectName:"moveSketch"
            x:pad.behind?0:pad.moveMode?0:109
            width:pad.behind?40:pad.moveMode?pad.width:Math.max(0,pad.width-229)
            height:pad.moveMode&&!pad.behind?pad.height:36
            property point origin
            property real sx
            property real sy
            preventStealing:true;hoverEnabled:true
            cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
            onPressed:m=>{origin=mapToItem(pad.parent,m.x,m.y);sx=pad.x;sy=pad.y}
            onPositionChanged:m=>{
                if(!pressed)return
                const p=mapToItem(pad.parent,m.x,m.y)
                if(Math.abs(p.x-origin.x)+Math.abs(p.y-origin.y)<3)return
                if(pad.floating)pad.detach()
                if(!pad.behind)pad.side="free"
                pad.px=Math.min(pad.available-pad.width,Math.max(0,sx+p.x-origin.x))
                pad.py=Math.max(0,sy+p.y-origin.y)
            }
        }
        Grid {
            visible:tools.showTools
            x:pad.behind?11:109+(pad.width-229-width)/2;y:14;columns:3;spacing:3
            Repeater {model:6;Rectangle {width:3;height:3;radius:2;color:Prefs.muted}}
        }
        Row {
            visible:!pad.behind;x:7;y:8;spacing:4
            Repeater {
                model:["#292734","#7660cf","#d45962","#218571"]
                Rectangle {
                    required property string modelData
                    width:22;height:22;radius:11;color:"transparent"
                    border.color:pad.ink===modelData&&!pad.moveMode?pad.colorFor(modelData):"transparent"
                    Rectangle {anchors.centerIn:parent;width:16;height:16;radius:8;color:pad.colorFor(parent.modelData)}
                    MouseArea {anchors.fill:parent;onClicked:{pad.ink=parent.modelData;pad.moveMode=false}}
                }
            }
        }
        Row {
            visible:tools.showTools
            x:pad.behind?42:parent.width-width-4;y:4
            BlockButton {
                objectName:"sketchMoveMode";visible:!pad.behind
                text:pad.moveMode?"✎":"✥";ink:Prefs.ink
                hint:pad.moveMode?"Рисовать":"Перемещать за холст"
                onClicked:pad.moveMode=!pad.moveMode
            }
            BlockButton {
                visible:!pad.behind;text:"↶";ink:Prefs.ink;hint:"Отменить штрих"
                enabled:pad.strokes.length>0
                onClicked:{pad.strokes=pad.strokes.slice(0,-1);canvas.requestPaint()}
            }
            BlockButton {
                id:dots;objectName:"sketchMenu";text:"•••";ink:Prefs.ink;hint:"Расположение рисунка"
                onClicked:menu.toggle()
                ChoiceMenu {
                    id:menu
                    options:["Слева от текста","Справа от текста","По центру","Свободно","За текстом","Удалить"]
                    selection:pad.sides.indexOf(pad.side)
                    onPicked:value=>pad.place(pad.sides[value])
                }
            }
            BlockButton {visible:!pad.behind;text:"×";ink:Prefs.ink;hint:"Свернуть рисунок";onClicked:pad.toggle()}
        }
        MouseArea {
            id:resize;objectName:"resizeSketch"
            visible:tools.showTools
            width:24;height:24
            anchors.right:parent.right;anchors.bottom:parent.bottom
            hoverEnabled:true;preventStealing:true;cursorShape:Qt.SizeFDiagCursor
            property point start
            property real sw
            property real limit
            onPressed:m=>{
                start=mapToItem(pad.parent,m.x,m.y);sw=pad.width
                limit=pad.floating||pad.side==="center"?pad.available:pad.available-pad.x
            }
            onPositionChanged:m=>{
                if(!pressed)return
                let p=mapToItem(pad.parent,m.x,m.y)
                const delta=(p.x-start.x+(p.y-start.y)*.55)/1.3025
                pad.preferred=Math.min(limit,Math.max(256,Math.round(sw+delta)))
            }
            onReleased:Qt.callLater(pad.reflow)
            onCanceled:Qt.callLater(pad.reflow)
            Rectangle {
                anchors.centerIn:parent;width:21;height:21;radius:7;color:resize.containsMouse?Prefs.soft:Prefs.card
                Repeater {model:2;Rectangle {x:index?10:4;y:index?12:9;width:index?6:12;height:2;radius:1;rotation:-45;color:Prefs.muted}}
            }
        }
    }
}
