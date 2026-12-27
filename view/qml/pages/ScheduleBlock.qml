import "../styles"
import QtQuick
import QtQuick.Controls.Basic

Rectangle {
    id:block
    required property var host
    required property var modelData
    required property var timeline
    required property var lane
    property var entry:modelData.item
    objectName:"block"+entry.uid
    property int start:host.minutes(entry.begin)
    property int end:host.minutes(entry.finish)
    property int delta:0
    property int days:0
    property bool resizing:false
    property bool moving:false
    property int first:start+(resizing?0:delta)
    property int last:end+delta
    property string interval:host.clock(first)+" – "+host.clock(last)
    width:Math.max(4,lane.width/modelData.n-5)
    x:3+modelData.col*lane.width/modelData.n+days*lane.width
    height:Math.max(21,(last-first)*timeline.hour/60-2)
    y:Math.min(lane.height-height,6+first*timeline.hour/60)
    radius:8;color:host.shade(entry);clip:true
    border.color:mouse.containsMouse||moving?stripe.color:"transparent"
    opacity:moving?0.86:1
    Rectangle {
        id:stripe
        color:Qt.darker(block.entry.tint||"#b5a6f0",1.18)
        width:4;radius:2;height:parent.height
    }
    Column {
        x:9;y:block.height>47?7:2;width:Math.max(0,block.width-14)
        spacing:2
        Text {
            text:(block.entry.important?"★ ":"")+block.entry.title
            textFormat:Text.PlainText;width:parent.width;elide:Text.ElideRight
            font.family:block.host.family;font.bold:true;font.pixelSize:block.width<110?11:13;color:"#24232b"
        }
        Text {text:block.interval;visible:block.height>=40;width:parent.width;elide:Text.ElideRight;font.family:block.host.family;font.pixelSize:11}
        Text {text:block.entry.location||"";textFormat:Text.PlainText;visible:block.height>=66;width:parent.width;elide:Text.ElideRight;font.family:block.host.family;font.pixelSize:11;color:"#444450"}
    }
    Rectangle {
        visible:mouse.containsMouse && block.height>26
        anchors.horizontalCenter:parent.horizontalCenter;y:parent.height-5
        width:Math.min(parent.width,24);height:2;color:stripe.color;radius:1
    }
    ToolTip.visible:moving || (mouse.containsMouse && !mouse.pressed)
    ToolTip.delay:moving?0:450
    ToolTip.text:entry.title+" · "+interval+(days?" · "+host.key(host.add(lane.d,days)):"")
    MouseArea {
        id:mouse;anchors.fill:parent;hoverEnabled:true;preventStealing:true
        property point origin
        cursorShape:(pressed?block.resizing:mouseY>height-8)?Qt.SizeVerCursor:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
        onPressed:e=>{
            origin=mapToItem(block.timeline,e.x,e.y)
            block.resizing=e.y>height-8
        }
        onPositionChanged:e=>{
            if(!pressed)return
            const p=mapToItem(block.timeline,e.x,e.y)
            const dx=p.x-origin.x,dy=p.y-origin.y
            if(!block.moving && Math.abs(dx)+Math.abs(dy)<5)return
            block.moving=true
            block.lane.z=10
            block.z=10
            const shift=Math.round(dy*60/block.timeline.hour/Prefs.step)*Prefs.step
            const min=block.resizing?Math.min(0,block.start+5-block.end):-block.start
            block.delta=Math.max(min,Math.min(1439-block.end,shift))
            if(!block.resizing)
                block.days=Math.max(-block.lane.index,Math.min(block.timeline.columns-1-block.lane.index,Math.round(dx/block.lane.width)))
        }
        function reset(){
            block.lane.z=0;block.z=0;block.moving=false;block.delta=0;block.days=0
        }
        onCanceled:reset()
        onReleased:{
            const moved=block.moving, changed=block.delta||block.days
            const d=block.host.add(block.lane.d,block.days),a=block.first,b=block.last
            reset()
            if(changed)block.host.moveEvent(block.entry,d,a,b)
            else if(!moved)block.host.editor.start(block.entry)
        }
    }
}
