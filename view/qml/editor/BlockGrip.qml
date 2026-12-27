import QtQuick

Item {
    id: grip
    anchors.fill: parent
    z: 10
    required property real minimum
    required property real reservedRight
    property real reservedLeft: 0
    property bool imageArea: false
    property real sx
    property real sy
    property real sw
    property real ratio
    property point origin
    property bool resizing: false
    readonly property bool active: moving.pressed || corner.pressed
    function begin(area,m,scale) {
        let box=grip.parent
        origin=area.mapToItem(box.parent,m.x,m.y)
        sx=box.x; sy=box.y; sw=box.width
        ratio=Math.max(0,(box.height-40)/Math.max(1,sw-12))
        resizing=scale
        box.parent.raiseBlock(box)
    }
    function change(area,m) {
        if(!area.pressed) return
        let box=grip.parent
        let point=area.mapToItem(box.parent,m.x,m.y)
        let dx=point.x-origin.x, dy=point.y-origin.y
        if(resizing) {
            let delta=(dx+dy*ratio)/(1+ratio*ratio)
            box.resizeRequested(Math.min(box.available-sx,Math.max(minimum,Math.round(sw+delta))))
        } else {
            box.parent.moveBlock(box,Math.round(Math.max(0,Math.min(box.available-box.width,sx+dx))),
                                Math.round(Math.max(0,sy+dy)))
        }
    }
    MouseArea {
        id:moving
        x:grip.reservedLeft
        width:Math.max(0,parent.width-x-grip.reservedRight)
        height:40
        hoverEnabled:true;preventStealing:true
        cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
        onPressed:m=>grip.begin(moving,m,false)
        onPositionChanged:m=>grip.change(moving,m)
    }
    MouseArea {
        id:picture
        visible:grip.imageArea
        y:40;width:parent.width;height:Math.max(0,parent.height-y)
        preventStealing:true;hoverEnabled:true
        cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
        onPressed:m=>grip.begin(picture,m,false)
        onPositionChanged:m=>grip.change(picture,m)
    }
    Grid {
        x:grip.reservedLeft+Math.max(0,(moving.width-width)/2)
        y:14;columns:3;spacing:3;visible:grip.reservedLeft>0
        Repeater {model:6;Rectangle {width:3;height:3;radius:2;color:moving.containsMouse?"#6355ad":"#aaa8b7"}}
    }
    MouseArea {
        id:corner
        width:26;height:26
        anchors.right:parent.right;anchors.bottom:parent.bottom
        hoverEnabled:true;preventStealing:true;cursorShape:Qt.SizeFDiagCursor
        onPressed:m=>grip.begin(corner,m,true)
        onPositionChanged:m=>grip.change(corner,m)
        Rectangle {
            anchors.centerIn:parent;width:21;height:21;radius:7
            color:corner.containsMouse||corner.pressed?"#7868c4":"#ecedf8ff"
            Repeater {
                model:2
                Rectangle {
                    x:index===0?4:10;y:index===0?9:12
                    width:index===0?12:6;height:2;radius:1;rotation:-45
                    color:corner.containsMouse||corner.pressed?"white":"#706987"
                }
            }
        }
    }
}
