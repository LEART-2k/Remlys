import QtQuick
import QtQuick.Controls.Basic

Rectangle {
    id:paper
    required property var record
    required property bool includeMedia
    required property bool plain
    required property bool mono
    required property bool small
    color:"white"
    radius:6
    function rows() {
        let out=[]
        function put(type,value){out.push({type:type,value:value})}
        put("brand","Remlys")
        put("title",record.title||"")
        for (const r of (record.entries||[record])) {
            if(record.entries)put("heading",r.title||"Без названия")
            if(r.kind)put("meta",[r.date,r.allDay?"Весь день":[r.begin,r.finish].filter(Boolean).join(" – "),r.location,r.kind===2?(r.done?"Выполнено":"Не выполнено"):""].filter(Boolean).join(" · "))
            if(r.plain)put("text",r.plain.replace(/\uFFFC/g,""))
            if(!includeMedia)continue
            let urls=[]
            for(const tag of ((r.html||"").match(/<img\b[^>]*>/gi)||[])){
                const m=tag.match(/\balt=["']((?:file:|data:image\/)[^"']+)["']/i)||tag.match(/\bsrc=["']((?:file:|data:image\/)[^"']+)["']/i)
                if(m)urls.push(m[1].replace(/&amp;/g,"&").replace(/&quot;/g,'"').replace(/&lt;/g,"<").replace(/&gt;/g,">"))
            }
            for(const p of (r.loosePhotos||[]))if(p.url)urls.push(String(p.url))
            for(const f of (r.files||[])){
                const u=String(f.url||f)
                if(!urls.includes(u))urls.push(u)
            }
            for(const url of urls){
                const pic=url.startsWith("data:image/") || /^file:\/\/\/(?!\/)/i.test(url)&&/\.(gif|jpe?g|png|bmp|webp|avif|heic|tiff?)([?#].*)?$/i.test(url)
                if(plain||!pic)put("meta",nameOf(url))
                else put(url.startsWith("data:image/gif;") || /\.gif([?#].*)?$/i.test(url)?"gif":"photo",url)
            }
            if(r.drawing && r.drawing.strokes && r.drawing.strokes.length)
                put(plain?"meta":"drawing",plain?"Рисунок":r.drawing.strokes)
        }
        return out
    }
    function nameOf(url){
        if(url.startsWith("data:")) return "Изображение"
        const name=url.split("/").pop()
        try{return decodeURIComponent(name)}catch(e){return name}
    }
    ListView {
        id:list
        objectName:"exportLiveList"
        anchors.fill:parent
        anchors.margins:14
        clip:true
        spacing:8
        boundsBehavior:Flickable.StopAtBounds
        ScrollBar.vertical:ScrollBar {policy:list.contentHeight>list.height?ScrollBar.AlwaysOn:ScrollBar.AlwaysOff}
        model:paper.visible?paper.rows():[]
        onModelChanged:positionViewAtBeginning()
        delegate:Loader {
            id:row
            required property var modelData
            readonly property string kind:modelData.type
            readonly property var value:modelData.value
            width:list.width-10
            sourceComponent:kind==="gif"?movie:kind==="photo"?photo:kind==="drawing"?sketch:label
            Component {
                id:label
                Text {
                    text:row.value;textFormat:Text.PlainText
                    font.pixelSize:row.kind==="title"?(paper.small?19:16):row.kind==="heading"?15:paper.small?13:12
                    font.bold:["title","heading","brand"].includes(row.kind)
                    color:!paper.mono && ["brand","meta","heading"].includes(row.kind)?"#315fb3":"#222938"
                    wrapMode:Text.Wrap
                    bottomPadding:row.kind==="brand"?9:0
                    Rectangle {visible:row.kind==="brand";width:parent.width;height:1;anchors.bottom:parent.bottom;color:parent.color}
                }
            }
            Component {
                id:movie
                AnimatedImage {
                    objectName:"exportLiveGif"
                    source:row.value;asynchronous:true;cache:false
                    height:status===AnimatedImage.Error?42:Math.min(190,width*.7)
                    fillMode:Image.PreserveAspectFit
                    playing:visible && row.y+height>list.contentY && row.y<list.contentY+list.height
                    Missing {visible:parent.status===AnimatedImage.Error}
                }
            }
            Component {
                id:photo
                Image {
                    objectName:"exportLivePhoto"
                    source:row.value;asynchronous:true;cache:false;autoTransform:true
                    sourceSize.width:720
                    height:status===Image.Error?42:Math.min(205,implicitWidth?width*implicitHeight/implicitWidth:150)
                    fillMode:Image.PreserveAspectFit
                    Missing {visible:parent.status===Image.Error}
                }
            }
            component Missing:Text {
                anchors.fill:parent
                text:"Не удалось открыть · "+paper.nameOf(parent.source.toString())
                color:"#a22939";font.pixelSize:12;wrapMode:Text.Wrap;maximumLineCount:2;elide:Text.ElideRight;textFormat:Text.PlainText
            }
            Component {
                id:sketch
                Canvas {
                    height:width*.55
                    onPaint:{
                        const c=getContext("2d")
                        c.clearRect(0,0,width,height)
                        c.lineWidth=2;c.lineCap="round";c.lineJoin="round"
                        for(const s of row.value){
                            const p=s.points
                            c.strokeStyle=s.color;c.beginPath();c.moveTo(p[0]*width,p[1]*height)
                            for(let i=2;i<p.length;i+=2)c.lineTo(p[i]*width,p[i+1]*height)
                            if(p.length===2)c.lineTo(p[0]*width+.1,p[1]*height)
                            c.stroke()
                        }
                    }
                }
            }
        }
    }
}
