import QtQuick
import QtQuick.Window

QtObject {
    id:manager
    required property var prefs
    required property var host
    property int screenIndex:-1
    property rect workArea:Qt.rect(0,0,0,0)
    readonly property var monitor:Qt.application.screens[screenIndex] || (host && host.screen) || Qt.application.screens[0]
    readonly property var bridge:typeof noticeScreens==="undefined"?null:noticeScreens
    readonly property rect area:{
        if(workArea.width>0 && workArea.height>0)return workArea
        const s=monitor
        if(!s)return Qt.rect(0,0,0,0)
        if(bridge){
            const r=bridge.areas[s.name]
            if(r && r.width>0)return r
        }
        // QDS exposes available dimensions without the work area's top-left.
        const dx=Math.max(0,s.width-s.desktopAvailableWidth)
        const dy=Math.max(0,s.height-s.desktopAvailableHeight)
        const safe=Qt.application.screens.length>1 && !dx && !dy?64:0
        return Qt.rect(s.virtualX+dx+safe,s.virtualY+dy+safe,s.width-2*(dx+safe),s.height-2*(dy+safe))
    }
    property var windows:[]
    readonly property Component factory:Component {NoticeWindow {}}
    signal responded(string uid,string action,int minutes)
    onAreaChanged:Qt.callLater(layout)
    onMonitorChanged:Qt.callLater(layout)
    function dismissUid(uid) {
        for(const w of windows.slice()) if(w && w.uid===uid) w.dismiss("close",0)
    }
    function push(uid,heading,description,system){
        const o={}
        for(const key of ["corner","skin","transparency","backgroundColor","accentColor","sizeIndex","seconds","appear","disappear","decoration","intensity","blur"])
            o[key]=prefs[key]
        const w=factory.createObject(null,{uid:uid,options:o,heading:heading,description:description,systemStyle:system})
        if(!w)return
        w.dismissed.connect(function(a,m){manager.responded(uid,a,m)})
        w.finished.connect(function(){
            manager.windows=manager.windows.filter(t=>t!==w)
            w.destroy()
            manager.layout()
        })
        w.interactingChanged.connect(updateHolds)
        windows=windows.concat([w])
        layout()
    }
    function updateHolds(){
        const pause=windows.some(w=>w.interacting)
        for(const w of windows)w.hold=pause
    }
    function layout(){
        if(!monitor || !windows.length || area.width<=0)return
        const positions=[]
        for(const w of windows){
            if(w.screen!==monitor)w.screen=monitor
            const x=Math.round(area.x+(w.rightSide?area.width-w.width-10:10))
            let y=Math.round(area.y+(w.bottomSide?area.height-w.height-10:10))
            for(const p of positions){
                if(x>=p.x+p.width || x+w.width<=p.x || p.bottom!==w.bottomSide)continue
                y=w.bottomSide?Math.min(y,p.y-w.height-2):Math.max(y,p.y+p.height+2)
            }
            const fits=y>=area.y && y+w.height<=area.y+area.height && !positions.some(p=>x<p.x+p.width && x+w.width>p.x && y<p.y+p.height && y+w.height>p.y)
            if(!fits && positions.length){
                w.visible=false
                continue
            }
            w.targetX=x;w.targetY=y
            positions.push({x:x,y:y,width:w.width,height:w.height,bottom:w.bottomSide})
            if(w.presented)w.visible=true
            else w.present()
        }
        updateHolds()
    }
    Component.onDestruction:{for(const w of windows){if(w){w.visible=false;w.destroy()}}}
}
