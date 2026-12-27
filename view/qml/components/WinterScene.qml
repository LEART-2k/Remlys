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
        opacity:Prefs.landscape>=3 ? (scene.quiet ? .34 : .88) : scene.quiet ? 0.32:Prefs.dark===(Prefs.landscape===2) ? 0.91:.39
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
            model:scene.visible && Prefs.data.snow ? Math.round(Prefs.data.snowAmount*(scene.snowOnly ? .65 : scene.quiet ? 1.28:2.05)):0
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
        Loader {
            active:scene.visible && !scene.quiet && !scene.snowOnly && Prefs.data.garland && Prefs.data.festiveTrim
            x:288;width:250;height:74
            enabled:false
            sourceComponent:Canvas {
                onPaint:{
                    const c=getContext("2d")
                    c.reset()
                    c.clearRect(0,0,width,height)
                    function spot(x,y,r,col){
                        c.beginPath();c.arc(x,y,r,0,Math.PI*2);c.fillStyle=col;c.fill()
                    }
                    function thread(x,y,a,b,col){
                        c.beginPath();c.moveTo(x,y);c.lineTo(a,b);c.lineWidth=1;c.strokeStyle=col;c.stroke()
                    }
                    for(const [x,y,r,tone] of [[22,36,9,""],[63,51,14,"#d13d59"],[106,30,8,"#489da4"],[150,48,13,""],[198,39,12,"#7261cf"],[232,29,6,""]]){
                        thread(x,7-5*Math.cos((x+288)/49),x,y-r,"#d6a657")
                        spot(x,y-r-5,1.8,"#ffdf89")
                        if(!tone){
                            const g=c.createRadialGradient(x,y,0,x,y,r*1.9)
                            g.addColorStop(0,"#ffcb51");g.addColorStop(1,"rgba(255,195,70,0)")
                            spot(x,y,r*1.9,g)
                            c.beginPath()
                            for(let j=0;j<10;j++){
                                const a=Math.PI*j/5-Math.PI/2,d=j%2?r*.46:r
                                c.lineTo(x+d*Math.cos(a),y+d*Math.sin(a))
                            }
                            c.closePath();c.fillStyle="#fff0b0";c.fill()
                            c.strokeStyle="#dda03d";c.stroke()
                        }else{
                            c.fillStyle="#d89e44";c.fillRect(x-3,y-r-3,6,6)
                            const g=c.createRadialGradient(x-r*.36,y-r*.42,0,x,y,r)
                            g.addColorStop(0,"#fffafa");g.addColorStop(.38,tone);g.addColorStop(.88,Qt.darker(tone,1.32));g.addColorStop(1,"#fff2e3")
                            spot(x,y,r,g)
                            for(let j=0;j<6;j++){
                                const a=j*Math.PI/3
                                thread(x,y+2,x+Math.sin(a)*r*.61,y+2+Math.cos(a)*r*.61,"#fff6de")
                            }
                            spot(x,y+2,1.8,"#fff6de")
                        }
                    }
                }
            }
        }
        Repeater {
            model:scene.visible && !scene.snowOnly && Prefs.data.garland? Math.ceil(scene.width/48):0
            Rectangle {
                required property int index
                x:index*48+22;y:4-5*Math.cos((x+4)/49)
                readonly property color lamp:["#ffc96c","#76ddff","#ff8c9b","#b499ff","#77e5bd","#ffdc84"][index%6]
                width:8;height:11;radius:5;color:Qt.lighter(lamp,1.22);border.color:lamp
                Rectangle {x:2;y:-2;width:4;height:3;radius:1;color:"#a58b5c"}
                Rectangle {anchors.centerIn:parent;width:29;height:29;radius:15;color:parent.lamp;opacity:.10}
                Rectangle {x:2;y:2;width:2;height:4;radius:1;color:"white"}
                Rectangle {anchors.centerIn:parent;width:18;height:18;radius:9;color:parent.lamp;opacity:.22}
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
