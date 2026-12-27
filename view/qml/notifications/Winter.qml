import QtQuick
import "../styles"

Item {
    id: winter
    property int intensity: 65
    clip:true
    Repeater {
        model:Math.round(winter.intensity*.32)
        Rectangle {
            width:2+index%3;height:width;radius:width/2;color:"white";opacity:.48
            x:((index*47+7)%101)*winter.width/101
            y:(index*31)%Math.max(1,winter.height)
            NumberAnimation on y {
                running:winter.visible && Prefs.data.animations
                from:-4;to:winter.height;duration:3700+index*109
                loops:Animation.Infinite
            }
        }
    }
    Repeater {
        model:14
        Item {
            x:(index+.5)*winter.width/14;y:4+7*Math.abs(Math.sin(index*Math.PI/6.5))
            Rectangle {width:winter.width/14+1;height:1;color:"#9975949a";visible:index<13;transformOrigin:Item.Left;rotation:8*Math.cos(index*.48)*(index>6?-1:1)}
            Rectangle {
                x:-7;y:-4;width:14;height:14;radius:7;color:index%3===0?"#95efff":"#ffcb71"
                opacity:.10+winter.intensity*.002
            }
            Rectangle {x:-2;y:0;width:5;height:6;radius:3;color:index%3===0?"#adfaff":"#ffe3a2"}
        }
    }
    Canvas {
        anchors.fill: parent
        opacity: .84
        onPaint: {
            const c=getContext("2d")
            c.clearRect(0,0,width,height)
            for(let edge=0;edge<2;edge++){
                c.save()
                if(edge){c.translate(width,0);c.scale(-1,1)}
                for(let t=0;t<2;t++){
                    const x=8+t*10, h=t?21:34
                    for(let k=0;k<4;k++){
                        let y=height-h+k*h*.18, w=3+k*1.6
                        c.fillStyle="#23506b"
                        c.beginPath();c.moveTo(x,y);c.lineTo(x-w,y+11);c.lineTo(x+w,y+11);c.fill()
                        c.fillStyle="#cee4fa"
                        c.beginPath();c.moveTo(x,y);c.lineTo(x-w,y+9);c.lineTo(x,y+6);c.lineTo(x+w,y+9);c.fill()
                    }
                }
                c.restore()
            }
        }
    }
    Repeater {
        model:5
        Rectangle {x:(index-1)*winter.width/3;y:winter.height-6-index%2*4;width:winter.width*.57;height:30;radius:15;color:"#c9ebf7ff";rotation:index%2?3:-3}
    }
}
