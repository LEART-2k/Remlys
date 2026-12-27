import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl as Impl
import "../components"
import "../styles"

Glass { festive:true;
    id:nav
    required property var categories
    required property int current
    signal picked(int value)
    readonly property bool small:width<160
    readonly property var colors:["#739bdd","#aa83ed","#eb7090","#dc9a39","#52b294","#6884e4","#39a6b0","#a38bdc"]
    radius:22;sheen:.55
    color:Prefs.liquid?Prefs.glass:Prefs.panel
    border.color:Prefs.line
    Text {
        x:20;y:18;visible:!nav.small;text:"Настройки"
        color:Prefs.ink;font.family:Prefs.title;font.pixelSize:Prefs.px(26);font.bold:true
    }
    Flickable {
        id:view;anchors.fill:parent;anchors.topMargin:nav.small?8:68;anchors.bottomMargin:10
        clip:true;contentWidth:width;contentHeight:8*step+16
        readonly property real step:Math.max(46,Math.min(60,(height-16)/8))
        boundsBehavior:Flickable.StopAtBounds;ScrollIndicator.vertical:ScrollIndicator{}
        Glass { festive:true;
            x:9;width:view.width-18
            property real dest:11+nav.current*view.step
            property real lead:dest
            property real tail:dest
            Behavior on lead {NumberAnimation{duration:Prefs.ms(175);easing.type:Easing.InOutCubic}}
            Behavior on tail {NumberAnimation{duration:Prefs.ms(220);easing.type:Easing.InOutCubic}}
            y:Math.min(lead,tail);height:view.step-6+Math.abs(lead-tail)
            radius:Math.min(22,height/2);tint:Prefs.soft;sheen:.8
        }
        Repeater {
            model:nav.categories
            Button {
                id:category;required property int index;required property var modelData
                objectName:"category"+index;x:9;y:11+index*view.step;width:view.width-18;height:view.step-6
                text:modelData[0];Accessible.selected:nav.current===index;hoverEnabled:true;padding:0
                onClicked:nav.picked(index)
                background:Rectangle {
                    radius:18;color:"transparent"
                    border.color:category.visualFocus?Prefs.focus:"transparent"
                    HoverPlate {control:category;selected:nav.current===category.index}
                }
                contentItem:Item {
                    Rectangle {
                        id:badge;width:32;height:32;radius:10;x:nav.small?(parent.width-width)/2:10
                        anchors.verticalCenter:parent.verticalCenter
                        readonly property color tone:nav.colors[category.index]
                        color:Qt.rgba(tone.r,tone.g,tone.b,.16)
                        Impl.IconImage {
                            anchors.centerIn:parent;sourceSize:Qt.size(19,19)
                            source:"../assets/"+category.modelData[2]+".svg"
                            color:Prefs.dark?Qt.lighter(badge.tone,1.3):Qt.darker(badge.tone,1.4)
                        }
                    }
                    Text {
                        visible:!nav.small;x:52;width:Math.max(0,parent.width-x-5);height:parent.height
                        text:category.text;color:Prefs.ink;font.family:Prefs.body;font.pixelSize:Prefs.px(15)
                        font.weight:category.index===nav.current?Font.DemiBold:Font.Normal
                        verticalAlignment:Text.AlignVCenter;fontSizeMode:Text.HorizontalFit;minimumPixelSize:11
                    }
                }
                Hint {text:nav.small?category.text:"";x:parent.width+8;y:(parent.height-height)/2}
            }
        }
    }
}
