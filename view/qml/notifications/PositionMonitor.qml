import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Item {
    id:monitor
    required property int corner
    signal picked(int value)
    readonly property var labels:["Слева сверху","Справа сверху","Слева снизу","Справа снизу"]
    implicitHeight:181
    opacity:enabled?1:.5
    Rectangle {
        anchors.horizontalCenter:parent.horizontalCenter
        y:149;width:32;height:24
        gradient:Gradient {
            GradientStop {position:0;color:"#77869a"}
            GradientStop {position:1;color:"#c4cedb"}
        }
    }
    Rectangle {
        y:171;anchors.horizontalCenter:parent.horizontalCenter
        width:89;height:6;radius:3;color:"#aab6c6";border.color:"#8897ac"
    }
    Rectangle {
        anchors.horizontalCenter:parent.horizontalCenter
        width:Math.min(268,parent.width);height:154;radius:13
        color:"#222c3c";border.color:"#8491a4"
        Rectangle {
            id:screen
            anchors.fill:parent;anchors.margins:6;radius:8
            gradient:Gradient {
                GradientStop {position:0;color:Prefs.dark?"#22365d":"#a8dafa"}
                GradientStop {position:.55;color:Prefs.dark?"#586599":"#7faff2"}
                GradientStop {position:1;color:"#3a5eac"}
            }
            Canvas {
                anchors.fill:parent;anchors.margins:2
                onWidthChanged:requestPaint()
                onPaint:{
                    const c=getContext("2d")
                    c.clearRect(0,0,width,height)
                    for(let i=0;i<4;i++){
                        c.beginPath()
                        c.moveTo(0,height*.48+10*i)
                        c.bezierCurveTo(width*.5,height*(1.15-.12*i),width*.65,-20+32*i,width,35+11*i)
                        c.lineTo(width,height-6);c.lineTo(0,height-6);c.closePath()
                        c.fillStyle=["rgba(255,255,255,0.22)","#648de0","#416ac6","#3651a5"][i];c.fill()
                    }
                }
            }
            Rectangle {
                anchors.bottom:parent.bottom;anchors.bottomMargin:2
                anchors.horizontalCenter:parent.horizontalCenter
                width:parent.width-6;height:11;radius:4;color:"#ad192a4a"
                Row {
                    anchors.centerIn:parent;spacing:4
                    Repeater {model:5;Rectangle {width:5;height:5;radius:1;color:["#76c5ff","#fcdb77","#7ce1d7","#e1bbff","#ffffff"][index]}}
                }
            }
            Item {
                id:desktop
                anchors.fill:parent;anchors.bottomMargin:13
                Repeater {
                    model:4
                    Button {
                        id:spot
                        required property int index
                        objectName:"corner"+index
                        width:desktop.width/2;height:desktop.height/2
                        x:index%2*width;y:Math.floor(index/2)*height
                        Accessible.name:monitor.labels[index]
                        Accessible.selected:index===monitor.corner
                        hoverEnabled:true
                        onClicked:monitor.picked(index)
                        background:Rectangle {
                            anchors.fill:parent;anchors.margins:3;radius:8
                            color:spot.hovered?"#26ffffff":"transparent"
                            border.color:spot.visualFocus?"white":"transparent"
                        }
                        Rectangle {
                            width:17;height:17;radius:9
                            x:spot.index%2?parent.width-width-12:12
                            y:spot.index>=2?parent.height-height-11:11
                            visible:spot.index!==monitor.corner
                            border.width:2;border.color:"white"
                            color:spot.hovered?"#baffffff":"#35ffffff"
                        }
                    }
                }
                Rectangle {
                    objectName:"positionCard"
                    x:monitor.corner%2?desktop.width-width-8:8
                    y:monitor.corner>=2?desktop.height-height-8:8
                    width:96;height:35;radius:8
                    color:Prefs.dark?"#282c3a":"#f8fbff";border.color:"#b9d1ff"
                    Behavior on x {NumberAnimation{duration:Prefs.ms(195);easing.type:Easing.InOutCubic}}
                    Behavior on y {NumberAnimation{duration:Prefs.ms(195);easing.type:Easing.InOutCubic}}
                    Rectangle {
                        x:7;y:8;width:19;height:19;radius:6;color:Prefs.accent
                        Text {anchors.centerIn:parent;text:"✓";font.bold:true;color:Prefs.contrast(Prefs.accent);font.pixelSize:13}
                    }
                    Text {x:32;y:4;text:"Remlys";font.family:Prefs.body;font.pixelSize:11;font.bold:true;color:Prefs.ink}
                    Rectangle {x:32;y:21;width:50;height:3;radius:2;color:Prefs.muted;opacity:.5}
                }
            }
        }
    }
}
