import QtQuick
import QtQuick.Window
import "../styles"

Window {
    id:win
    objectName:"remlysNotice"
    transientParent:null
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus | Qt.NoDropShadowWindowHint
    color:"transparent"
    visible:false
    required property var options
    required property string uid
    required property string heading
    required property string description
    required property bool systemStyle
    property bool closingNow:false
    property bool presented:false
    property bool hold:false
    readonly property int pad:12
    readonly property bool rightSide:options.corner%2===1
    readonly property bool bottomSide:options.corner>=2
    readonly property bool interacting:card.choosing || hover.hovered
    property int targetX:0
    property int targetY:0
    property real progress:0
    readonly property int animationType:closingNow?options.disappear:options.appear
    signal dismissed(string action,int minutes)
    signal finished()
    width:card.width+2*pad
    height:card.height+2*pad
    x:targetX+Math.round(animationType===1?(rightSide?1:-1)*10*(1-progress):0)
    y:targetY+Math.round(animationType===1?(bottomSide?1:-1)*10*(1-progress):0)
    Behavior on targetY {enabled:win.presented && !win.closingNow;NumberAnimation {duration:Prefs.ms(185);easing.type:Easing.OutCubic}}
    function present(){
        if(presented)return
        presented=true
        visible=true
        motion.to=1
        motion.start()
    }
    function dismiss(action,minutes){
        if(closingNow)return
        motion.stop()
        closingNow=true
        dismissed(action,minutes)
        motion.to=0
        motion.start()
    }
    onClosing:close=>{close.accepted=false;dismiss("close",0)}
    NumberAnimation {
        id:motion;target:win;property:"progress"
        duration:win.animationType===3?0:Prefs.ms(win.closingNow?165:210)
        easing.type:Easing.OutCubic
        onFinished:if(win.closingNow){win.visible=false;win.finished()}
    }
    Item {
        anchors.fill:parent
        opacity:win.progress
        scale:win.animationType===2?.86+.14*win.progress:1
        transformOrigin:win.bottomSide?(win.rightSide?Item.BottomRight:Item.BottomLeft):(win.rightSide?Item.TopRight:Item.TopLeft)
        HoverHandler {id:hover}
        Repeater {
            model:6
            Rectangle {
                anchors.centerIn:parent;anchors.verticalCenterOffset:2
                width:card.width+2*index+2;height:card.height+2*index+2
                radius:card.radius+index+1;color:"#0809172a"
            }
        }
        // Frosted backing uses only the window's own pixels.
        Rectangle {
            visible:!win.systemStyle && win.options.blur>0
            anchors.centerIn:parent
            width:card.width;height:card.height;radius:card.radius
            color:card.paint
            opacity:.62*win.options.blur/100
        }
        NoticeCard {
            id:card;anchors.centerIn:parent
            prefix:"desktop";systemStyle:win.systemStyle
            prefs:win.options;skin:systemStyle?0:prefs.skin
            heading:win.heading;description:win.description
            width:systemStyle?364:[316,364,420][prefs.sizeIndex]
            timed:win.presented && !win.closingNow && win.progress===1
            stackPaused:win.hold
            onAction:(a,m)=>win.dismiss(a,m)
        }
    }
}
