import QtQuick
Rectangle {
    id:pad
    objectName:"drawing"
    property real available
    property real preferred:340
    signal resizeRequested(real value)
    onResizeRequested:value=>preferred=value
    readonly property string blockKey:"sketch"
    property var strokes:[]
    property bool expanded:false
    property string ink:"#292734"
    visible:expanded
    width:Math.min(available,preferred)
    height:canvas.height+60
    color:"white";radius:12;border.color:"#dcd9e8"
    function restore(data) {
        strokes=data?data.strokes.slice():[]
        preferred=data?data.width:340
        expanded=strokes.length>0
        ink="#292734"
        canvas.requestPaint()
    }
    function exportData() {return strokes.length?{width:preferred,strokes:strokes.slice()}:null}
    Row {
        x:10;y:6;spacing:6
        Repeater {
            model:["#292734","#7660cf","#d45962","#218571"]
            delegate:Rectangle {
                required property string modelData
                width:22;height:22;radius:11;y:4
                border.color:pad.ink===modelData?modelData:"transparent"
                Rectangle {anchors.centerIn:parent;width:16;height:16;radius:8;color:parent.modelData}
                MouseArea {anchors.fill:parent;onClicked:pad.ink=parent.modelData}
            }
        }
    }
    Row {
        y:6;anchors.right:parent.right;anchors.rightMargin:7
        BlockButton {text:"↶";hint:"Отменить штрих";enabled:pad.strokes.length>0;onClicked:{pad.strokes=pad.strokes.slice(0,-1);canvas.requestPaint()}}
        BlockButton {text:"×";hint:"Свернуть рисунок";onClicked:pad.expanded=false}
    }
    Canvas {
        id:canvas;x:6;y:40;width:pad.width-12;height:Math.round(width*0.55)
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        onVisibleChanged:if(visible) requestPaint()
        onPaint:{
            let ctx=getContext("2d")
            ctx.clearRect(0,0,width,height)
            ctx.fillStyle="#faf9fe"
            ctx.fillRect(0,0,width,height)
            ctx.lineCap="round";ctx.lineJoin="round";ctx.lineWidth=width/150
            for(let s of pad.strokes) {
                let a=s.points
                ctx.strokeStyle=s.color
                ctx.beginPath()
                ctx.moveTo(a[0]*width,a[1]*height)
                ctx.lineTo(a[0]*width+0.01,a[1]*height)
                for(let i=2;i<a.length;i+=2) ctx.lineTo(a[i]*width,a[i+1]*height)
                ctx.stroke()
            }
        }
        MouseArea {
            anchors.fill:parent;preventStealing:true;cursorShape:Qt.CrossCursor
            onPressed:m=>{
                pad.parent.raiseBlock(pad)
                pad.strokes=pad.strokes.concat([{color:pad.ink,points:[m.x/width,m.y/height]}])
                canvas.requestPaint()
            }
            onPositionChanged:m=>{
                if(!pressed||!pad.strokes.length) return
                pad.strokes[pad.strokes.length-1].points.push(Math.min(1,Math.max(0,m.x/width)),Math.min(1,Math.max(0,m.y/height)))
                canvas.requestPaint()
            }
        }
    }
    property real autoY:0
    readonly property var location:parent ? parent.positions[blockKey] : null
    x:location?Math.max(0,Math.min(available-width,location.x)):0
    y:location?location.y:autoY
    z:location?location.z:0
    onHeightChanged:if(parent) Qt.callLater(parent.arrange)
    onVisibleChanged:if(parent) Qt.callLater(parent.arrange)
    BlockGrip {minimum:240;reservedLeft:122;reservedRight:71}
}
