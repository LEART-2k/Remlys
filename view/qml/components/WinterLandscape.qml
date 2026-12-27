import QtQuick
import "../styles"
import "Festive.js" as Festive

Canvas {
    id:sky
    property int styleIndex:0
    property bool darkMode:Prefs.dark
    onDarkModeChanged:requestPaint()
    onStyleIndexChanged:requestPaint()
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    onVisibleChanged:if(visible) requestPaint()
    onPaint:{
        if(width<1 || height<1) return
        const c=getContext("2d"), w=width,h=height
        c.reset()
        if(styleIndex>=3){
            Festive.draw(c,w,h,styleIndex,darkMode)
            return
        }
        const night=styleIndex===2, warm=styleIndex===1
        const p=[["#a3d8fb","#e7f6ff","#a3c8ed","#7aa6cb","#4178a3","#f6fcff"],
                 ["#ffceb4","#ffeed6","#d7aaa2","#ab8885","#21625b","#fff9ee"],
                 ["#111941","#6553aa","#433e80","#292e60","#161f43","#adbff3"]][styleIndex]
        c.clearRect(0,0,w,h)
        const g=c.createLinearGradient(0,0,0,h*.9)
        g.addColorStop(0,p[0]);g.addColorStop(1,p[1])
        c.fillStyle=g;c.fillRect(0,0,w,h)
        function dot(x,y,r,col){
            c.fillStyle=col;c.beginPath();c.arc(x,y,r,0,Math.PI*2);c.fill()
        }
        if(night) {
            for(let i=0;i<130;i++)dot(w*((i*.618)%1),h*.7*((i*.3271)%1),.4+i%3*.35,"#dbe9ff")
            for(let i=0;i<48;i++){
                c.beginPath();c.moveTo(0,h*.42)
                c.bezierCurveTo(w*.44,h*(-.28+i*.009),w*.56,h*(.58+i*.004),w,h*(-.12+i*.008))
                c.lineWidth=h*.011
                c.strokeStyle="rgba(64,244,218,0.085)";c.stroke()
            }
        }
        function hill(y,a,col,phase) {
            c.beginPath();c.moveTo(0,h)
            for(let i=0;i<=120;i++) c.lineTo(w*i/120,h*(y+a*Math.sin(i*.091+phase)+.013*Math.cos(i*.22)))
            c.lineTo(w,h);c.closePath();c.fillStyle=col;c.fill()
        }
        function fir(x,y,s,lit) {
            for(let k=0;k<5;k++) {
                const b=y-s*(.67-.168*k),r=s*(.098+k*.044)
                for(let j=0;j<2;j++){
                    const d=b-j*s*.067, edge=r*(1-j*.19)
                    c.fillStyle=j?p[5]:p[4]
                    c.beginPath();c.moveTo(x,d-s*.33);c.lineTo(x-edge,d)
                    c.quadraticCurveTo(x-r*.4,d+s*.026,x,d-s*.054)
                    c.quadraticCurveTo(x+r*.6,d+s*.027,x+edge,d)
                    c.closePath();c.fill()
                }
                if(lit) for(let m=-2;m<=2;m++)dot(x+m*r*.35,b-s*(.032+.012*m),Math.max(1,s*.007),"#ffcf65")
            }
        }
        hill(.794,.054,p[2],.2)
        hill(.836,.04,p[3],2)
        c.globalAlpha=.6
        for(let i=0;i<85;i++) fir(i*w/84,h*(.932+.024*Math.cos(i*.2)),h*(.05+.091*((i*.618)%1)),false)
        c.globalAlpha=1
        hill(.92,.032,p[5],4)
        fir(.884*w,.936*h,.24*h,false)
        fir(.953*w,.947*h,Math.min(.5*h,.31*w),true)
        fir(.043*w,.96*h,.32*h,warm)
        hill(.974,.018,night?"#829bd7":warm?"#ffe6d2":"#d9efff",2)
    }
}
