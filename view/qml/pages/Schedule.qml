import "../components"
import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Item {
    id: page
    objectName: "schedulePage"
    Theme { id: theme }
    property var editor
    property string family
    property string heading
    property bool calendar: true
    property date selected: new Date()
    property date now: new Date()
    property int tab: 0
    property int filter: 0
    readonly property int pad: width < 700 ? 16 : 36
    readonly property var all: editor ? editor.records.filter(r=>r.kind===1).sort((a,b)=>time(a)-time(b)) : []
    readonly property var rows: editor ? editor.records.filter(r =>
        r.kind===1 && (!tab || (tab===1 && r.allDay) || (tab===2 && r.repeatIndex) || (tab===3 && r.important))
        && (!filter || (filter===1 && r.location) || (filter===2 && r.alarmIndex))
    ).sort((a,b)=>time(a)-time(b)) : []
    readonly property var buckets: {
        const dates={}
        for(let r of rows) (dates[r.date] || (dates[r.date]=[])).push(r)
        return dates
    }
    function key(d){return Qt.formatDate(d,"dd.MM.yyyy")}
    function add(d,n){return new Date(d.getFullYear(),d.getMonth(),d.getDate()+n,12)}
    function minutes(t){return Number(t.slice(0,2))*60+Number(t.slice(3))}
    function clock(m){return ("0"+Math.floor(m/60)).slice(-2)+":"+("0"+m%60).slice(-2)}
    function time(r){
        const p=r.date.split(".")
        return new Date(+p[2],p[1]-1,+p[0],0,r.allDay?0:minutes(r.begin)).getTime()
    }
    function shade(r){return Qt.tint(r.tint || "#b5a6f0","#99ffffff")}
    function createEntry(d,h){
        const date=d || (calendar?selected:new Date())
        const start=h?Math.min(1438,Math.round(minutes(h)/5)*5):540
        editor.start({kind:1,date:key(date),begin:clock(start),finish:clock(Math.min(1439,start+Prefs.length))})
    }
    function saved(d){
        tab=0;filter=0;selected=d
        planner.jump()
    }
    function moveEvent(r,d,start,end){
        const date=key(d), begin=clock(start), finish=clock(end)
        const updated=Object.assign({},r,{date,begin,finish,stamp:date+"  "+begin+" – "+finish})
        if(!editor.patch(r,{date,begin,finish}))return
        editor.saveRequested(updated)
    }
    onVisibleChanged:if(visible) now=new Date()
    Timer {interval:60000;running:page.visible;repeat:true;onTriggered:page.now=new Date()}

    Row {
        x:page.pad;y:25;spacing:12
        Text {text:"Расписание";font.family:page.heading;font.bold:true;font.pixelSize:page.width<650?25:32;color:theme.ink}
        Rectangle {
            anchors.verticalCenter:parent.verticalCenter
            width:badge.width+22;height:28;radius:14;color:Prefs.panel
            Text {id:badge;color:Prefs.ink;anchors.centerIn:parent;text:page.rows.length;font.family:page.family;font.bold:true;font.pixelSize: Prefs.px(15)}
        }
    }
    component Tool: Button {
        id:tool
        property bool active:false
        width:38;height:36;display:AbstractButton.IconOnly
        icon.width:19;icon.height:19;hoverEnabled:true
        icon.color: Prefs.ink
        Hint {text: (filters.visible) ? "" : parent.text}
        background:Glass { festive:true;

            radius:10;color:tool.active?Prefs.soft:Prefs.card;hot:tool.hovered&&!tool.active;pushed:tool.down
            border.color:tool.active||tool.visualFocus?Prefs.focus:Prefs.line
        }
    }
    Row {
        anchors.right:parent.right;anchors.rightMargin:page.pad;y:27;spacing:8
        Tool {
            objectName:"exportSchedule";icon.source:"../assets/editorIcons/export.svg"
            text:"Экспорт списка событий";enabled:page.all.length>0;opacity:enabled?1:.4
            onClicked:page.editor.exportRecord({title:"Расписание",section:1,entries:page.all,filtered:page.rows})
        }
        Tool {objectName:"showCalendar";icon.source:"../assets/icons/calendar.svg";text:"Календарь";active:page.calendar;onClicked:page.calendar=true}
        Tool {objectName:"showList";icon.source:"../assets/editorIcons/list.svg";text:"Список";active:!page.calendar;onClicked:page.calendar=false}
        Tool {
            icon.source:"../assets/icons/filter.svg";objectName:"scheduleFilterTool";text:"Фильтр";active:filters.visible || page.filter!==0;onClicked:filters.toggle()
            ChoiceMenu {
                id: filters
                options: ["Все события", "С местом", "С уведомлением"]
                selection: page.filter
                onPicked: value => page.filter = value
            }
        }
    }
    SlidingTabs {
        x:page.pad;y:80;width:parent.width-2*x
        labels:["Все события","На весь день","Повторяющиеся","Важные"];current:page.tab;prefix:"scheduleTab"
        onPicked:value=>{page.tab=value}
    }
    ReminderCalendar {
        id:planner;host:page;schedule:true;mode:Prefs.data.scheduleView
        anchors.fill:parent;anchors.margins:page.pad;anchors.topMargin:134;anchors.bottomMargin:20
        visible:page.calendar
    }
    ListView {
        id:events;anchors.fill:planner;visible:!page.calendar;clip:true;spacing:8
        model:page.rows
        ScrollBar.vertical:ScrollBar{}
        section.property:"date"
        section.delegate:Text {
            required property string section
            text:section===page.key(page.now)?"Сегодня":section
            font.family:page.heading;font.bold:true;font.pixelSize: Prefs.px(19);topPadding:10;bottomPadding:5
        }
        delegate:Button {
            id:row
            required property var modelData
            width:events.width-8;height:width<580?104:72
            onClicked:page.editor.readEntry(modelData)
            background:Glass { festive:true;
radius:12;color:Prefs.card;hot:row.hovered;pushed:row.down;border.color:theme.outline}
            Rectangle {x:12;y:12;width:5;height:44;radius:2;color:row.modelData.tint||"#b5a6f0"}
            Text {
                color:Prefs.ink;x:24;y:row.width<580?18:(row.height-height)/2
                text:row.modelData.allDay?"Весь день":row.modelData.begin+" – "+row.modelData.finish
                font.family:page.family;font.pixelSize: Prefs.px(14)
            }
            Column {
                x:Math.max(150,Prefs.px(140));width:Math.max(0,(row.width<580?row.width:quick.x)-x-14)
                y:row.width<580?Math.max(6,(54-height)/2):(row.height-height)/2;spacing:4
                Text {color:Prefs.ink;width:parent.width;elide:Text.ElideRight;textFormat:Text.PlainText;text:row.modelData.title;font.family:page.family;font.bold:true;font.pixelSize: Prefs.px(16)}
                Text {width:parent.width;elide:Text.ElideRight;textFormat:Text.PlainText;text:row.modelData.location||"";visible:!!text;color:Prefs.muted;font.family:page.family}
            }
            NoteActions {
                id:quick;editor:page.editor;entry:row.modelData
                anchors.right:parent.right;anchors.rightMargin:15
                y:row.width<580?row.height-height-12:(row.height-height)/2
            }
        }
    }
    Column {
        visible:!page.calendar && events.count===0
        anchors.centerIn:events
        width:events.width
        spacing:10
        readonly property bool filtered:page.filter!==0 || page.tab!==0
        id:emptyEvents
        AnimatedImage {
            objectName:"scheduleCat"
            anchors.horizontalCenter:parent.horizontalCenter
            visible:Prefs.data.mascot && events.height>170
            height:Math.min(126,events.height-100)
            width:height*1.1
            fillMode:Image.PreserveAspectFit
            source:visible ? (Prefs.winter?"../assets/gifs/winter/tea.gif":"../assets/gifs/tea.gif") : ""
            playing:visible && Prefs.data.animations
        }
        Text {
            objectName:"scheduleEmptyTitle"
            width:parent.width;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap
            text:emptyEvents.filtered?"Нет подходящих событий":"Планы подождут. Время для чая!"
            font.family:page.heading;font.bold:true;font.pixelSize:Prefs.px(22);color:Prefs.ink
        }
        Text {
            width:parent.width;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap
            text:emptyEvents.filtered?"Попробуй изменить фильтры":"Нажми «Создать…», чтобы добавить событие"
            font.family:page.family;font.pixelSize:Prefs.px(14);color:Prefs.muted
        }
    }
}
