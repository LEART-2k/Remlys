import QtQuick
import "../styles"

Item {
    id:scene
    property bool quiet:false
    property bool snowOnly:false
    readonly property bool moving: visible && Prefs.data.animations && Window.window && Window.window.visibility !== Window.Minimized
    Loader {
        anchors.fill:parent
        active:scene.visible && !scene.snowOnly
        sourceComponent:WinterLandscape {styleIndex:Prefs.landscape}
        opacity:scene.quiet ? 0.32:Prefs.dark===(Prefs.landscape===2) ? 0.91:.39
    }
    Item {
        anchors.fill:parent;clip:true
        id:field
        property real elapsed:0
        readonly property var crystals:["powder","frost","lace"]
        FrameAnimation {
            running:scene.moving && flakes.count>0 && Prefs.data.snowSpeed>0
            onTriggered:field.elapsed+=Math.min(.06,frameTime)*Prefs.data.snowSpeed/25
        }
        Repeater {
            id:flakes
            model:scene.visible && Prefs.data.snow ? Math.round(Prefs.data.snowAmount*(scene.snowOnly ? .65 : scene.quiet ? 1.05:1.55)):0
            Image {
                required property int index
                objectName:"snowflake"+index
                // Stable positions keep existing flakes in place when density changes.
                readonly property real seed: ((index+1)*.754877666)%1
                readonly property real phase: 6.283185*((index*.41421356)%1)
                readonly property int depth: seed<.45 ? 0 : seed<.83 ? 1 : 2
                readonly property real rate: .022+.012*depth+.013*((index*.30278)%1)
                readonly property real sway: phase+field.elapsed*(.48+.29*seed)
                readonly property real origin: ((index+.5)*.618033989)%1
                source:"../assets/snow/"+field.crystals[depth]+".svg"
                sourceSize:Qt.size(64,64)
                smooth:true
                mipmap:true
                width:(depth===0 ? 6 : depth===1 ? 12 : 20)+Math.round((index*.73205%1)*5)
                height:width
                opacity:(scene.quiet ? .78 : 1)*(.48+depth*.19)
                readonly property real drift:(9+depth*7)*Math.sin(sway)+8*Math.sin(field.elapsed*.28)
                // Keep most of the editor snow in the exposed margins.
                readonly property real lane:scene.snowOnly && index%3!==0 ?
                    (index%2 ? .016+origin*.045 : .984-origin*.045) : origin
                x:lane*field.width-width/2+drift*(scene.snowOnly ? .4 : 1)
                y:(field.height+2*height)*(((index+.5)*.569840296+field.elapsed*rate)%1)-height
                rotation:phase*57.2958+field.elapsed*(index%2 ? -1 : 1)*(5+seed*11)
            }
        }
    }
    Item {
        width:parent.width;height:24
        visible:!scene.snowOnly && Prefs.data.garland
        Canvas {
            anchors.fill:parent
            onWidthChanged:requestPaint()
            onPaint:{
                const c=getContext("2d")
                c.clearRect(0,0,width,height)
                c.beginPath()
                for(let i=0;i<=width;i+=2)c.lineTo(i,7-5*Math.cos(i/49))
                c.strokeStyle="#99aa8143";c.lineWidth=1.2;c.stroke()
            }
        }
        Repeater {
            model:scene.visible && !scene.snowOnly && Prefs.data.garland? Math.ceil(scene.width/64):0
            Rectangle {
                required property int index
                x:index*64+25;y:4-5*Math.cos((x+4)/49)
                width:9;height:9;radius:5;color:"#fff8ce";border.color:"#ffca69"
                Rectangle {anchors.centerIn:parent;width:18;height:18;radius:9;color:"#40ffcf61"}
                SequentialAnimation on opacity {
                    running:scene.moving && Prefs.data.garland
                    loops:Animation.Infinite
                    NumberAnimation {to:.52;duration:1100+index%4*230}
                    NumberAnimation {to:1;duration:1300}
                }
            }
        }
    }
}
