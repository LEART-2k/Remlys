import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Item {
    id: photoHost
    required property var field
    required property var viewport
    property bool playing:false
    property bool readOnly:false
    enabled:!readOnly
    function deselect(){ chosen=-1 }
    // A transparent float reserves space. Only the delegate paints the actual media.
    readonly property string spacer:"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR42mNgAAIAAAUAAen63NgAAAAASUVORK5CYII="
    function prepare(html) {
        return html.replace(/<img [^>]+>/g,function(t){
            if(t.indexOf("float:")<0 || t.includes(spacer)) return t
            return t.replace(/src="(file:[^"]+)"/,'src="'+spacer+'" alt="$1"')
        })
    }
    property var loose: []
    property var marker:null
    property real sketchBottom:0
    function cleanHtml(){
        return field.text.replace(/<img [^>]*alt="remlys:sketch"[^>]*>/g,"")
    }
    property var pictures: []
    property int chosen: -1
    property real photoBottom: 0
    property var pending: []
    property bool busy: pending.length>0
    signal failed(string reason)
    width: field.width
    height: Math.max(field.height, photoBottom, viewport.height)
    z: 3
    function reset(items) {
        chosen=-1
        probe.source=""
        pending=[]
        loose=(items||[]).slice()
        refresh()
    }
    function escapeUrl(s) {
        return s.replace(/&/g,"&amp;").replace(/"/g,"&quot;").replace(/</g,"&lt;").replace(/>/g,"&gt;")
    }
    function tag(p) {
        return '<img src="'+spacer+'" alt="'+escapeUrl(p.url)+'" width="'+Math.round(p.w)+'" height="'+Math.round(p.h)+'" style="float: '+p.side+';" />'
    }
    function refresh() {
        let list=[], end=0
        if (field.text.includes("<img ")) {
            const str=field.getText(0,field.length)
            let i=-1
            for (let t of (field.text.match(/<img [^>]+>/g)||[])) {
                i=str.indexOf("\uFFFC",i+1)
                if(i<0) break
                const src=t.match(/alt="([^"]+)"/), side=t.match(/float:\s*(left|right)/)
                const w=t.match(/width="(\d+)"/), h=t.match(/height="(\d+)"/)
                if(!src||!side||!w||!h) continue
                let p={url:src[1].replace(/&quot;/g,'"').replace(/&amp;/g,"&"),side:side[1],w:+w[1],h:+h[1],pos:i}
                p.x=p.side==="left"?0:Math.max(0,width-p.w)
                p.y=field.positionToRectangle(i+1).y
                for(let prev of list) {
                    if(p.y<prev.y+prev.h && (prev.side===p.side || prev.w+p.w>width))
                        p.y=prev.y+prev.h

                }
                list.push(p)
            }
        }
        marker=list.find(p=>p.url==="remlys:sketch")||null
        list=list.filter(p=>p.url!=="remlys:sketch")
        loose.forEach((v,j)=>list.push(Object.assign({},v,{idx:j,x:Math.min(v.x,Math.max(0,width-v.w))})))
        for(let p of list) end=Math.max(end,p.y+p.h+(p.side==="free"?52:0))
        photoBottom=end
        if(JSON.stringify(list)!==JSON.stringify(pictures)) pictures=list
        if(chosen>=list.length) chosen=-1
    }
    Connections {
        target:photoHost.field
        function onTextChanged(){ Qt.callLater(photoHost.refresh) }
        function onContentHeightChanged(){ Qt.callLater(photoHost.refresh) }
    }
    onWidthChanged:Qt.callLater(refresh)
    function add(urls) {
        pending=pending.concat(urls)
        Qt.callLater(load)
    }
    function load() {
        if(!pending.length) return
        probe.source=pending[0]
        if(probe.status===Image.Ready || probe.status===Image.Error) finish()
    }
    Image {
        id:probe; visible:false; asynchronous:true; autoTransform:true
        sourceSize.width:1200
        onStatusChanged:if(status===Image.Ready||status===Image.Error) Qt.callLater(photoHost.finish)
    }
    function finish() {
        if(!pending.length || !probe.source.toString() || probe.status===Image.Loading) return
        let url=pending[0]
        pending=pending.slice(1)
        if(probe.status===Image.Ready) {
            let ratio=probe.implicitHeight/Math.max(1,probe.implicitWidth)
            // Free placement never creates a float in the text document.
            const w=Math.min(224,Math.floor(width))
            const h=Math.max(1,Math.round((w-12)*ratio))
            refresh()
            const y=Math.max(field.height,photoBottom,sketchBottom)+12
            loose=loose.concat([{url:url,w:w,h:h,side:"free",x:12,y:y}])
            refresh()
            chosen=pictures.length-1
            Qt.callLater(function(){
                viewport.contentY=Math.min(y,Math.max(0,photoBottom-viewport.height+6))
            })
        } else failed("Не удалось открыть фото. Попробуй PNG или JPG.")
        probe.source=""
        Qt.callLater(load)
    }
    function put(p,pos) {
        field.insert(pos,tag(p))
        field.cursorPosition=Math.min(pos+1,field.length)
        field.forceActiveFocus()
        refresh()
        chosen=pictures.findIndex(v=>v.pos===pos)
    }
    function erase(p) {
        chosen=-1
        if(p.idx!==undefined) loose=loose.filter((v,j)=>j!==p.idx)
        else {
            // Rebuild the document after removing a float. Qt 6.8 otherwise keeps its old exclusion area.
            field.remove(p.pos,p.pos+1)
            const html=field.text
            field.clear()
            field.text=html
        }
        refresh()
    }
    function apply(p,side,x,y,w) {
        const scale=p.h/Math.max(1,p.w-(p.side==="free"?12:0))
        w=Math.max(150,Math.round(w))
        let q={url:p.url,side:side,w:w,h:Math.max(1,Math.round((w-(side==="free"?12:0))*scale)),x:Math.round(x),y:Math.round(y)}
        let pos=p.pos
        erase(p)
        if(side!=="free" && side!=="behind" && (p.idx!==undefined || Math.abs(y-p.y)>5)) {
            pos=y<field.pitch/2?0:field.positionAt(0,Math.min(field.height-1,y+1))
            if(pos<0)pos=field.length
        }
        if(side==="free"||side==="behind") {
            loose=loose.concat([q])
            refresh()
            chosen=pictures.length-1
        } else put(q,Math.min(field.length,Math.max(0,pos)))
    }
    Repeater {
        model:photoHost.pictures
        delegate:Item {
            id:box
            required property int index
            required property var modelData
            objectName:"photo_"+index
            readonly property bool selected:photoHost.chosen===index
            property bool moving:false
            property point origin
            property real dx:0
            property real dy:0
            property real dw:0
            x:Math.max(0,Math.min(photoHost.width-width,modelData.x+dx))
            y:Math.max(0,modelData.y+dy)
            width:Math.min(photoHost.width,modelData.w+dw)
            readonly property bool card:modelData.side==="free"
            readonly property real ratio:modelData.h/Math.max(1,modelData.w-(card?12:0))
            height:card?52+Math.max(1,(width-12)*ratio):width*ratio
            z:selected?10:1
            function begin(area,m) {
                photoHost.chosen=index
                origin=area.mapToItem(photoHost,m.x,m.y)
            }
            function commit(resize) {
                if(!moving) return
                moving=false
                let side=modelData.side
                if(!resize && !behind)side="free"
                const xx=x, yy=y, ww=width
                dx=0;dy=0;dw=0
                photoHost.apply(modelData,side,xx,yy,ww)
            }
            readonly property bool behind:modelData.side==="behind"
            readonly property bool movie:modelData.url.startsWith("data:image/gif;") || /\.gif$/i.test(modelData.url)
            Rectangle {
                id:surface
                objectName:"surface_"+box.index
                parent:box.behind?photoHost.parent:box
                x:box.behind?box.x:0; y:box.behind?box.y:0
                width:box.width;height:box.height
                z:box.behind?0.5:0
                opacity:box.behind?0.38:1
                color:box.behind?"transparent":Prefs.dark?Qt.darker(Prefs.panel,1.29):"white"
                radius:box.card?12:0
                border.width:box.card?1:0
                border.color:Prefs.line
                Text {
                    visible:box.card
                    x:12;y:0;height:36;width:Math.max(1,parent.width-82)
                    verticalAlignment:Text.AlignVCenter;elide:Text.ElideMiddle
                    color:Prefs.ink;textFormat:Text.PlainText;font.pixelSize:13
                    text:box.modelData.url.startsWith("data:") ? "Фото" : decodeURIComponent(box.modelData.url.split("/").pop())
                }
                Loader {
                    id:display;anchors.fill:parent
                    anchors.leftMargin:box.card?6:0;anchors.rightMargin:anchors.leftMargin
                    anchors.topMargin:box.card?36:0;anchors.bottomMargin:box.card?16:0
                    sourceComponent:box.movie?animation:still
                }
                Component {id:animation;AnimatedImage {
                    objectName:"movie_"+box.index
                    source:box.modelData.url;playing:photoHost.playing
                    fillMode:Image.PreserveAspectFit;cache:false
                }}
                Component {id:still;Image {
                    source:box.modelData.url;autoTransform:true;asynchronous:true
                    fillMode:Image.PreserveAspectFit;sourceSize.width:1600
                }}
                Text {
                    anchors.centerIn:parent;width:parent.width
                    horizontalAlignment:Text.AlignHCenter;wrapMode:Text.Wrap
                    visible:display.item && display.item.status===Image.Error
                    color:Prefs.ink;text:"Файл недоступен"
                }
            }
            HoverHandler {id:over}
            MouseArea {
                id:moveArea
                // An unselected background leaves the text editable except at the grip.
                enabled:!box.behind || box.selected 
                acceptedButtons:Qt.LeftButton|Qt.RightButton
                onClicked:m=>{
                    if(m.button===Qt.RightButton) menu.open()
                    else if(box.behind && box.selected) {
                        let pt=mapToItem(photoHost.field,m.x,m.y)
                        photoHost.deselect()
                        photoHost.field.forceActiveFocus()
                        photoHost.field.cursorPosition=pt.y>=photoHost.field.height?photoHost.field.length:Math.max(0,photoHost.field.positionAt(pt.x,pt.y))
                    }
                }
                anchors.fill:parent;preventStealing:true;hoverEnabled:true
                cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
                onPressed:m=>box.begin(this,m)
                onPositionChanged:m=>{
                    if(!pressed)return
                    let p=mapToItem(photoHost,m.x,m.y)
                    if(Math.abs(p.x-box.origin.x)+Math.abs(p.y-box.origin.y)<4&&!box.moving)return
                    box.moving=true
                    box.dx=p.x-box.origin.x
                    box.dy=p.y-box.origin.y
                }
                onReleased:box.commit(false)
                onCanceled:{box.dx=0;box.dy=0;box.moving=false}
            }
            BlockButton {
                objectName:"removeMedia_"+box.index
                visible:!photoHost.readOnly && box.card;ink:Prefs.ink
                x:box.width-width-4;y:3
                text:"×";hint:"Убрать из записи"
                onClicked:photoHost.erase(box.modelData)
            }
            MouseArea {
                id:corner
                objectName:"resizeMedia_"+box.index
                visible:!photoHost.readOnly && (box.card || box.selected)
                anchors.right:parent.right;anchors.bottom:parent.bottom
                width:26;height:26;preventStealing:true;hoverEnabled:true
                cursorShape:Qt.SizeFDiagCursor
                Rectangle {
                    anchors.centerIn:parent;width:21;height:21;radius:7
                    color:corner.containsMouse||corner.pressed?Prefs.soft:Prefs.card
                    Repeater {
                        model:2
                        Rectangle {
                            x:index===0?4:10;y:index===0?9:12
                            width:index===0?12:6;height:2;radius:1;rotation:-45
                            color:Prefs.muted
                        }
                    }
                }
                onPressed:m=>box.begin(this,m)
                onPositionChanged:m=>{
                    if(!pressed)return
                    const p=mapToItem(photoHost,m.x,m.y)
                    const k=box.ratio
                    const delta=((p.x-box.origin.x)+(p.y-box.origin.y)*k)/(1+k*k)
                    const limit=box.modelData.idx!==undefined?photoHost.width-box.x:photoHost.width*0.8
                    box.moving=true
                    box.dw=Math.max(150,Math.min(limit,box.modelData.w+delta))-box.modelData.w
                }
                onReleased:box.commit(true)
                onCanceled:{box.dw=0;box.moving=false}
            }
            MouseArea {
                id:grip
                objectName:"moveBackground_"+box.index
                visible:box.behind && (over.hovered || pressed || box.selected)
                anchors.top:parent.top;anchors.left:parent.left
                width:30;height:26;hoverEnabled:true;preventStealing:true
                cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
                Rectangle {
                    anchors.fill:parent;color:Prefs.card;radius:8;border.color:Prefs.line
                    Text {anchors.centerIn:parent;text:"✥";color:Prefs.ink;font.pixelSize:17}
                }
                onPressed:m=>box.begin(this,m)
                onPositionChanged:m=>{
                    if(!pressed)return
                    let p=mapToItem(photoHost,m.x,m.y)
                    box.moving=true
                    box.dx=p.x-box.origin.x
                    box.dy=p.y-box.origin.y
                }
                onReleased:box.commit(false)
                onCanceled:{box.dx=0;box.dy=0;box.moving=false}
            }
            Button {
                id:dots
                objectName:"mediaMenu_"+box.index
                visible:!photoHost.readOnly && !box.moving && (box.card || box.selected || over.hovered || menu.visible)
                x:Math.max(0,box.width-width-(box.card?35:8));y:5
                width:32;height:26;padding:0;focusPolicy:Qt.NoFocus
                Accessible.name:"Расположение изображения"
                contentItem:Text {text:"•••";color:Prefs.ink;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
                background:Rectangle {radius:9;color:dots.hovered?Prefs.hover:box.card?"transparent":Prefs.card}
                onClicked:{if(menu.visible)menu.close();else {photoHost.chosen=box.index;menu.open()}}
                Popup {
                    id:menu; objectName:"mediaActions"
                    parent:dots
                    closePolicy:Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
                    property int cols:1
                    width:cols===1?202:3*154+12
                    height:cols===1?222:82
                    padding:6;focus:true;margins:6
                    function positionMenu(){
                        const overlay=Overlay.overlay
                        if(!overlay)return
                        const pt=dots.mapToItem(overlay,0,0)
                        const card=box.mapToItem(overlay,0,0)
                        const view=photoHost.viewport.mapToItem(overlay,0,0)
                        const l=Math.max(view.x,card.x),r=Math.min(view.x+photoHost.width,card.x+box.width)
                        const t=Math.max(view.y,card.y),b=Math.min(view.y+photoHost.viewport.height,card.y+box.height)
                        let px,py
                        cols=1
                        if(r+216<=overlay.width || l>=216){
                            px=(r+216<=view.x+photoHost.width || l<216)?r+8:l-210
                            py=pt.y
                        }else{
                            if(t<236 && overlay.height-b<236)cols=3
                            px=pt.x+dots.width-width
                            py=t>=height+14?t-height-8:b+8
                        }
                        x=Math.max(6,Math.min(overlay.width-width-6,px))-pt.x
                        y=Math.max(6,Math.min(overlay.height-height-6,py))-pt.y
                    }
                    onAboutToShow:positionMenu()
                    Connections {
                        target:photoHost.viewport
                        function onContentYChanged(){if(menu.visible) menu.close()}
                        function onWidthChanged(){if(menu.visible) menu.close()}
                        function onHeightChanged(){if(menu.visible) menu.close()}
                    }
                    background:Rectangle {radius:13;color:Prefs.card;border.color:Prefs.line}
                    contentItem:Grid {
                        columns:menu.cols
                        id:items
                        Repeater {
                            model:["left","right","center","free","behind","trash"]
                            delegate:Button {
                                required property string modelData
                                id:option
                                objectName:"photo_"+modelData
                                width:menu.cols===1?190:154;height:35
                                text:({"left":"Слева от текста","right":"Справа от текста","center":"По центру","free":"Свободно","behind":"За текстом","trash":"Удалить"})[modelData]
                                contentItem:Text {
                                    text:(option.modelData===box.modelData.side?"✓  ":"    ")+option.text
                                    verticalAlignment:Text.AlignVCenter;font.pixelSize:14
                                    color:option.modelData==="trash"?(Prefs.dark?"#ff939c":"#b02c37"):Prefs.ink
                                }
                                background:Rectangle {radius:8;color:option.hovered?Prefs.hover:option.modelData===box.modelData.side?Prefs.soft:"transparent"}
                                onClicked:{
                                    menu.close()
                                    const p=box.modelData
                                    if(modelData==="trash"){photoHost.erase(p);return}
                                    let cx=modelData==="center"?(photoHost.width-box.width)/2:box.x
                                    photoHost.apply(p,modelData==="center"?"free":modelData,cx,box.y,box.width)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
