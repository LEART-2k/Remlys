import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Button {
    id: tile
    required property int index
    objectName: "appearance"+index
    property bool selected: Prefs.data.appearance===index
    text: ["Светлая","Тёмная","Системная",decodeURIComponent(Qt.atob("RmVtbWUlMjBTb3VsZSUyMCUyMCVFMiU5OSVBMQ=="))][index]
    Accessible.name: text
    Accessible.checked: selected
    onClicked: Prefs.applyMode(index)
    height: Math.round(width*0.46)+38
    padding:0
    background:Item{}
    component Mini:Item {
        id:mini;property bool night:false
        Rectangle {
            anchors.fill:parent
            color:tile.index===3?"#21111b":mini.night?"#24242e":"#ffffff"
            radius:12
            Rectangle {
                height:parent.height;width:parent.width*0.29
                topLeftRadius:12;bottomLeftRadius:12
                color:tile.index===3?"#3a1c2a":mini.night?"#30303a":"#f5f5f8"
                Text {
                    x:parent.width*0.12;y:parent.height*0.06
                    text:"Remlys";font.family:Prefs.jost.name
                    font.pixelSize:Math.max(8,Math.min(14,parent.width/5))
                    color:mini.night?"#ffffff":"#202025"
                }
                Repeater {
                    model:5
                    Rectangle {
                        x:parent.width*0.12;y:parent.height*(index===4?0.83:0.23+index*0.135)
                        width:parent.width*0.76;height:parent.height*0.084;radius:4
                        color:index===4?Prefs.accent:index===0?(mini.night?"#777687":"#33333a"):(mini.night?"#484856":"#dedee6")
                    }
                }
            }
            Repeater {
                model:4
                Rectangle {
                    x:parent.width*0.33;y:parent.height*(0.1+index*0.21)
                    height:parent.height*0.17;width:parent.width*0.62
                    radius:5;color:tile.index===3?"#552636":mini.night?"#383844":"#fcfcff"
                    border.color:mini.night?"#565661":"#e6e5ec"
                    Rectangle {
                        x:parent.width*0.05;anchors.verticalCenter:parent.verticalCenter
                        height:parent.height*0.58;width:height;radius:3
                        color:Prefs.accent;opacity:0.65
                    }
                    Rectangle {
                        x:parent.width*0.22;anchors.verticalCenter:parent.verticalCenter
                        height:parent.height*0.28;width:parent.width*(index%2?0.53:0.65);radius:4
                        color:tile.index===3?"#f59db0":mini.night?"#757488":"#e2e1ed"
                    }
                }
            }
        }
    }
    contentItem:Item {
        Item {
            width:parent.width;height:parent.height-38
            Mini {anchors.fill:parent;night:tile.index===1 || tile.index===3}
            Item {
                visible:tile.index===2
                width:parent.width/2;height:parent.height;x:width;clip:true
                Mini {width:parent.width*2;height:parent.height;x:-parent.width;night:true}
            }
            Rectangle {
                anchors.fill:parent;radius:12;color:"transparent"
                border.width:tile.selected?3:1
                border.color:tile.selected||tile.visualFocus?Prefs.focus:Prefs.line
                HoverPlate {control:tile;selected:tile.selected}
            }
            Rectangle {
                visible:tile.selected;width:24;height:24;radius:12
                x:parent.width-width-8;y:8;color:Prefs.accent;border.color:"#a0808090"
                Text {anchors.centerIn:parent;text:"✓";font.bold:true;font.pixelSize:16;color:Prefs.contrast(Prefs.accent)}
            }
        }
        Text {
            anchors.bottom:parent.bottom;anchors.bottomMargin:4;anchors.horizontalCenter:parent.horizontalCenter
            width:parent.width;horizontalAlignment:Text.AlignHCenter;fontSizeMode:Text.HorizontalFit;minimumPixelSize:9;text:tile.text;color:Prefs.ink;font.family:Prefs.title;font.bold:true
            font.pixelSize:Prefs.px(tile.width<135?11:tile.width<190?14:18)
        }
    }
}
