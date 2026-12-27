import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs as Native
import QtCore
import "../styles"

Popup {
    id:sheet
    objectName:"exportSheet"
    parent:Overlay.overlay
    anchors.centerIn:parent
    width:Math.min(790,parent.width-36)
    height:Math.min(576,parent.height-36)
    modal:true;focus:true;padding:22
    closePolicy:Popup.CloseOnEscape
    background:Glass {tint:Prefs.card;radius:22;border.color:Prefs.line}
    Overlay.modal:Rectangle {color:"#64202a3b"}
    readonly property var bridge:typeof pdfExport!=="undefined" ? pdfExport : null
    property bool showLive:false
    readonly property bool live:!bridge || webMode || (showLive && media.checked && !plainMode)
    property var record:({})
    readonly property string suffix:["pdf","docx","txt","html"][formats.current]
    readonly property bool plainMode:formats.current===2
    property string plainPreview:""
    property int pageNumber:0
    property int pages:0
    property string status:""
    property bool success:false
    property var sourceRecord:({})
    property var choices:[]
    readonly property bool webMode:formats.current===3
    function showRecord(item) {
        showLive=false
        sourceRecord=item
        choices=[]
        if(item.entries){
            const all=item.entries
            const t=new Date()
            const today=Qt.formatDate(t,"dd.MM.yyyy")
            const tomorrow=Qt.formatDate(new Date(t.getFullYear(),t.getMonth(),t.getDate()+1),"dd.MM.yyyy")
            function deadline(r) {
                const d=r.date.split(".")
                const h=(r.allDay?"23:59":(r.finish||r.begin||"23:59")).split(":")
                return new Date(+d[2],d[1]-1,+d[0],+h[0],+h[1],59,999)
            }
            const list=[{name:["Все заметки","Все события","Все напоминания"][item.section],rows:all},
                        {name:"По текущим фильтрам",rows:item.filtered}]
            function add(name,condition){ list.push({name:name,rows:all.filter(condition)}) }
            if(item.section){
                add(item.section===2?"Просроченные":"Прошедшие",r=>!r.done && deadline(r)<t)
                add("Сегодня",r=>!r.done && r.date===today)
                add("Завтра",r=>!r.done && r.date===tomorrow)
                add("Предстоящие",r=>!r.done && deadline(r)>=t)
                if(item.section===2){
                    add("Позже",r=>!r.done && deadline(r)>=t && r.date!==today && r.date!==tomorrow)
                    add("Выполненные",r=>r.done)
                }else{
                    add("На весь день",r=>r.allDay)
                    add("С местом",r=>r.location)
                    add("С уведомлением",r=>r.alarmIndex)
                }
                add("Повторяющиеся",r=>r.repeatIndex)
            }
            add("Важные",r=>r.important)
            add("Закреплённые",r=>r.pinned)
            choices=list
        }
        scope.currentIndex=0
        record=item.entries?{title:item.title,entries:item.entries}:item
        controls.contentY=0
        success=false
        open()
        refresh()
    }
    function choose(index){
        const option=choices[index]
        record={title:sourceRecord.title+(index?" · "+option.name:""),entries:option.rows}
        refresh()
    }
    function refresh(){
        success=false
        pages=0
        pageNumber=0
        preview.source=""
        plainPreview=""
        if(record.entries && !record.entries.length){
            status="В категории нет записей"
            if(bridge)bridge.clear()
            return
        }
        if(!bridge){
            status="Для сохранения запусти main.py из папки проекта."
            return
        }
        const result=bridge.prepare(record,{format:suffix,small:!webMode && paper.current===1,mono:!webMode && styleTab.current===1,media:media.checked})
        if(result.error){status=result.error;preview.source="";return}
        plainPreview=result.plain||""
        pages=plainMode?1:result.count
        status=result.missing ? "Недоступных изображений — "+result.missing+". Проверь исходные файлы." : ""
        preview.source=plainMode||webMode?"":bridge.preview(0)
    }
    function move(delta){
        pageNumber+=delta
        preview.source=bridge.preview(pageNumber)
    }
    function saveTo(url) {
        const err=bridge.save(url)
        success=!err
        status=err || "Файл сохранён"
    }
    onClosed:{preview.source="";record=({});sourceRecord=({});choices=[];plainPreview="";if(bridge)bridge.clear()}
    Native.FileDialog {
        id:saveDialog;objectName:"pdfFilePicker"
        fileMode:Native.FileDialog.SaveFile
        title:"Сохранить "+sheet.suffix.toUpperCase()
        nameFilters:[["PDF (*.pdf)","Word (*.docx)","Текст (*.txt)","HTML (*.html)"][formats.current]]
        defaultSuffix:sheet.suffix
        onAccepted:sheet.saveTo(selectedFile)
    }
    component Ink:Text {
        font.family:Prefs.body;font.pixelSize:Prefs.px(14);color:Prefs.ink
        textFormat:Text.PlainText
    }
    component Btn:Button {
        id:b
        height:38;horizontalPadding:14
        font.family:Prefs.body;font.pixelSize:Prefs.px(14)
        palette.buttonText:Prefs.ink
        opacity:enabled?1:.4
        background:Glass {hot:b.hovered;pushed:b.down;ring:b.visualFocus;radius:14;border.color:Prefs.line}
    }
    contentItem:Item {
        Ink {text:"Экспорт";font.family:Prefs.title;font.pixelSize:Prefs.px(24);font.bold:true}
        SlidingTabs {
            visible:!!sheet.bridge && media.checked && !sheet.plainMode && !sheet.webMode
            anchors.right:parent.right;width:268;stretch:true
            labels:["Страницы","С анимацией"];prefix:"liveTab"
            current:sheet.showLive?1:0
            onPicked:v=>sheet.showLive=v===1
        }
        Rectangle {
            id:panel;y:50;width:parent.width*.46;height:parent.height-y
            color:Prefs.dark?"#191e29":"#e6ebf2";radius:16
            Image {
                id:preview;objectName:"pdfPreview"
                anchors.fill:parent;anchors.margins:15;anchors.bottomMargin:sheet.pages>1?58:15
                fillMode:Image.PreserveAspectFit;cache:false;mipmap:true
                visible:!sheet.live && !sheet.plainMode
            }
            Flickable {
                visible:!!sheet.bridge && sheet.plainMode
                anchors.fill:parent;anchors.margins:15;clip:true
                contentHeight:txt.implicitHeight
                ScrollBar.vertical:ScrollBar {}
                Ink {
                    id:txt;width:parent.width;font.family:"Consolas";wrapMode:Text.Wrap
                    text:sheet.plainPreview
                    onTextChanged:parent.parent.contentY=0
                }
            }
            ExportMedia {
                anchors.fill:parent;anchors.margins:15
                visible:sheet.live
                record:sheet.record
                includeMedia:media.checked
                plain:sheet.plainMode
                mono:!sheet.webMode && styleTab.current===1
                small:!sheet.webMode && paper.current===1
            }
            Row {
                visible:!sheet.live && sheet.pages>1;spacing:12;anchors.horizontalCenter:parent.horizontalCenter;y:parent.height-48
                Btn {text:"‹";objectName:"pdfPrev";width:38;enabled:sheet.pageNumber>0;onClicked:sheet.move(-1)}
                Ink {text:(sheet.pageNumber+1)+" / "+sheet.pages;anchors.verticalCenter:parent.verticalCenter}
                Btn {text:"›";objectName:"pdfNext";width:38;enabled:sheet.pageNumber+1<sheet.pages;onClicked:sheet.move(1)}
            }
        }
        Flickable {
            id:controls
            x:panel.width+24;y:50;width:parent.width-x;height:buttons.y-y-12
            contentHeight:settings.height;clip:true;boundsBehavior:Flickable.StopAtBounds
            ScrollBar.vertical:ScrollBar {}
            Column {
                id:settings;width:parent.width-8;spacing:10
                Ink {text:sheet.record.title||"Без названия";width:parent.width;elide:Text.ElideRight;font.bold:true;font.pixelSize:Prefs.px(18)}
                RemlysCombo {
                    id:scope;objectName:"exportScope";width:parent.width
                    visible:sheet.choices.length>0
                    model:sheet.choices.map(c=>c.name+"  ·  "+c.rows.length)
                    popup.height:Math.min(popup.implicitHeight,sheet.height-190)
                    onActivated:index=>sheet.choose(index)
                }
                Ink {visible:sheet.choices.length>0 && !sheet.pages && !!sheet.status;text:sheet.status;width:parent.width;wrapMode:Text.Wrap;color:Prefs.muted}
                SlidingTabs {
                    id:formats;objectName:"exportFormats";width:parent.width;stretch:true;labels:["PDF","Word","TXT","HTML"]
                    prefix:"fileFormat";current:0;onPicked:v=>{current=v;sheet.refresh()}
                }
                Ink {visible:!sheet.plainMode && !sheet.webMode;text:"Размер бумаги";topPadding:6;color:Prefs.muted}
                SlidingTabs {id:paper;visible:!sheet.plainMode && !sheet.webMode;width:parent.width;stretch:true;labels:["A4","A5"];prefix:"pdfPaper";current:0;onPicked:v=>{current=v;sheet.refresh()}}
                Ink {visible:!sheet.plainMode && !sheet.webMode;text:"Оформление";topPadding:6;color:Prefs.muted}
                SlidingTabs {id:styleTab;visible:!sheet.plainMode && !sheet.webMode;width:parent.width;stretch:true;labels:["Фирменное","Строгое"];prefix:"pdfStyle";current:0;onPicked:v=>{current=v;sheet.refresh()}}
                Item {
                    width:parent.width;height:44
                    Ink {text:sheet.plainMode?"Имена вложений":"Фото, рисунки и имена файлов";anchors.verticalCenter:parent.verticalCenter}
                    RemlysSwitch {id:media;objectName:"pdfMedia";checked:true;anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;onToggled:sheet.refresh()}
                }
                Ink {
                    width:parent.width;wrapMode:Text.Wrap;color:Prefs.muted;font.pixelSize:Prefs.px(13)
                    text:!media.checked?"Без вложений":sheet.plainMode?"TXT сохраняет только текст и имена вложений.":sheet.webMode?"Один файл с фото и анимированными GIF. Открой в браузере без интернета.":formats.current===1?"В DOCX войдут фото, GIF и рисунки. Разметка в Word может отличаться от предпросмотра.":"После текста идут фото, первый кадр GIF, рисунок и имена файлов."
                }
                Ink {width:parent.width;wrapMode:Text.Wrap;visible:!!text && (!sheet.choices.length || sheet.pages>0);text:sheet.status;color:sheet.success?(Prefs.dark?"#86dfbd":"#167052"):Prefs.ink}
            }
        }
        Row {
            id:buttons;spacing:10;anchors.right:parent.right;anchors.bottom:parent.bottom
            Btn {objectName:"pdfCancel";text:sheet.success?"Готово":"Закрыть";onClicked:sheet.close()}
            Btn {
                id:save;objectName:"pdfSave";text:"Сохранить "+sheet.suffix.toUpperCase();enabled:sheet.pages>0
                palette.buttonText:Prefs.liquid?Prefs.ink:"white"
                background:Facet {button:save;action:true;glass:Prefs.liquid;corner:16}
                onClicked:{
                    let base=(sheet.record.title||"Remlys").replace(/[\\/:*?"<>|\x00-\x1f]/g,"_").slice(0,90).trim().replace(/[. ]+$/,"")
                    if(!base || /^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\.|$)/i.test(base))base="Remlys_"+base
                    saveDialog.selectedFile=StandardPaths.writableLocation(StandardPaths.DocumentsLocation)+"/"+encodeURIComponent(base)+"."+sheet.suffix
                    saveDialog.open()
                }
            }
        }
    }
}
