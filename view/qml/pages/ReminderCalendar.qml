import "../components"
import "../styles"
import QtQuick
import QtQuick.Controls.Basic

Item {
    id: cal
    property bool schedule:false
    signal jump()
    objectName:schedule?"schedulePlanner":"planner"
    required property var host
    property int mode:2
    readonly property date day:host.selected
    readonly property date monday:host.add(day,-((day.getDay()+6)%7))
    readonly property var names:["Январь","Февраль","Март","Апрель","Май","Июнь","Июль","Август","Сентябрь","Октябрь","Ноябрь","Декабрь"]
    readonly property var labels:["Пн","Вт","Ср","Чт","Пт","Сб","Вс"]
    readonly property color weekendInk: Prefs.dark ? "#ffacb7" : "#b33950"
    readonly property color weekendWash: Prefs.dark ? "#18ff829b" : "#10dd3854"
    function weekend(d) {
        return Prefs.data.highlightWeekends && (d.getDay()===0 || d.getDay()===6)
    }
    function format(d,s){return Qt.locale("ru_RU").toString(d,s)}
    function weekTitle(){
        const end=host.add(monday,6)
        return format(monday,monday.getMonth()===end.getMonth()?"d":"d MMM")+" – "+format(end,"d MMMM yyyy")
    }
    function step(n){
        if(mode<2){host.selected=host.add(day,mode===0?n:7*n);return}
        let m=day.getMonth()+n*(mode===2?1:12)
        let y=day.getFullYear()
        host.selected=new Date(y,m,Math.min(day.getDate(),new Date(y,m+1,0).getDate()),12)
    }
    function openDay(d){host.selected=d;mode=0}
    function entries(d){return host.editor ? host.editor.entriesOn(host.rows,host.key(d)) : []}
    readonly property var weekEntries: {
        let week = []
        for(let i=0;i<7;++i) week=week.concat(entries(host.add(monday,i)))
        return week
    }
    Row {
        height:34;spacing:10
        Button {objectName:"prevDate";text:"‹";font.pixelSize:26;width:34;height:34;flat:true;onClicked:cal.step(-1)}
        Text {
            anchors.verticalCenter:parent.verticalCenter
            text:[cal.format(cal.day,"d MMMM yyyy"),cal.weekTitle(),cal.names[cal.day.getMonth()]+" "+cal.day.getFullYear(),String(cal.day.getFullYear())][cal.mode]
            font.family:host.heading;font.bold:true;font.pixelSize: Prefs.px(22);color:Prefs.ink
        }
        Button {objectName:"nextDate";text:"›";font.pixelSize:26;width:34;height:34;flat:true;onClicked:cal.step(1)}
    }
    Button {
        visible:cal.schedule
        objectName:"todaySchedule"
        anchors.right:parent.right;height:34
        text:"Сегодня";font.family:host.family
        background:Rectangle {radius:10;color:Prefs.card;border.color:Prefs.line;HoverPlate {}}
        onClicked:{host.selected=new Date();cal.jump()}
    }
    Glass {
        id:bar;y:46;width:parent.width;height:38;radius:19;color:Prefs.panel
        Glass {
            x:3+cal.mode*width;y:3;width:(parent.width-6)/4;height:32;radius:16;color:Prefs.soft
            Behavior on x { NumberAnimation { duration: Prefs.ms(200);easing.type:Easing.OutCubic } }
        }
        Row {
            x:3
            Repeater {
                model:["День","Неделя","Месяц","Год"]
                Button {
                    objectName:"mode"+index
                    text:modelData;font.family:host.family;font.pixelSize: Prefs.px(14);font.bold:cal.mode===index
                    width:(bar.width-6)/4;height:38
                    palette.buttonText:Prefs.ink
                    background:Item{}
                    onClicked:cal.mode=index
                }
            }
        }
    }
    Loader {
        id:body
        anchors.fill:parent;anchors.topMargin:102
        active:cal.visible
        sourceComponent:cal.mode===3?yearView:cal.mode===2?monthView:timeView
        onLoaded:fade.restart()
        NumberAnimation {id:fade;target:body;property:"opacity";from:0.25;to:1;duration: Prefs.ms(180)}
    }
    component EventChip: Button {
        id:ev
        required property var modelData
        property var record:modelData
        objectName:"event"+record.uid
        text:(record.allDay?"":record.begin+" ")+record.title
        padding:4
        leftPadding:!cal.schedule && width>250?38:4
        Button {
            visible:!cal.schedule && ev.width>250
            objectName:"timelineDone"+ev.record.uid
            x:8;anchors.verticalCenter:parent.verticalCenter
            width:21;height:21;padding:0;text:ev.record.done?"✓":""
            Accessible.name:ev.record.done?"Вернуть":"Выполнить"
            background:Rectangle {radius:11;border.color:"#888890";color:"#90ffffff"}
            onClicked:host.change(ev.record,{done:!ev.record.done})
        }
        hoverEnabled:true
        Hint {text:parent.text}
        background:Rectangle {radius:8;color:host.shade(ev.record);border.color:ev.visualFocus?Prefs.focus:"transparent";HoverPlate {control:ev}}
        contentItem:Text {
            text:ev.text;textFormat:Text.PlainText;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
            color:"#292533";font.family:host.family;font.pixelSize:ev.width>210?14:11;font.strikeout:!!ev.record.done
        }
        onClicked:host.editor.readEntry(record)
    }
    component Month: Rectangle {
        id:month
        color:Prefs.surface
        property bool mini:false
        property int m:cal.day.getMonth()
        property date first:new Date(cal.day.getFullYear(),m,1,12)
        property int shift:(first.getDay()+6)%7
        property int weeks:Math.ceil((shift+new Date(first.getFullYear(),m+1,0).getDate())/7)
        property int headerSize:mini?44:32
        border.color:Prefs.line;radius:10
        Button {
            visible:month.mini
            objectName:"month"+month.m
            text:cal.names[month.m];font.family:host.heading;font.bold:true;font.pixelSize: Prefs.px(15)
            flat:true;x:6;height:26
            onClicked:{host.selected=month.first;cal.mode=2}
        }
        Repeater {
            model:7
            Text {
                x:index*width;width:month.width/7;y:month.mini?26:0;height:month.mini?18:32
                horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
                color:Prefs.data.highlightWeekends && index>=5 ? cal.weekendInk : Prefs.ink;text:cal.labels[index];font.family:host.family;font.pixelSize:month.mini?10:14;font.bold:!month.mini
            }
        }
        Repeater {
            model:month.weeks*7
            Item {
                id:cell
                required property int index
                property date d:host.add(month.first,index-month.shift)
                property bool inside:d.getMonth()===month.m
                property bool activeDay:host.key(d)===host.key(cal.day)
                property var items:cal.entries(d)
                property int slotsAvailable:Math.max(0,Math.floor((height-26)/22))
                property int shown:items.length>slotsAvailable?Math.max(0,slotsAvailable-1):items.length
                width:month.width/7;height:(month.height-month.headerSize-4)/month.weeks
                x:(index%7)*width;y:month.headerSize+Math.floor(index/7)*height
                visible:inside||!month.mini
                objectName:"date"+host.key(d)
                readonly property bool weekend:cal.weekend(d)
                Rectangle {
                    anchors.fill:parent;anchors.margins:1
                    visible:cell.weekend
                    color:cal.weekendWash
                    radius:month.mini?4:2
                }
                Rectangle {visible:!month.mini;width:parent.width;height:1;color:Prefs.line}
                Rectangle {visible:!month.mini && cell.index%7>0;height:parent.height;width:1;color:Prefs.line}
                MouseArea {
                    anchors.fill:parent
                    cursorShape:Qt.PointingHandCursor
                    onClicked:cal.openDay(cell.d)
                }
                Rectangle {
                    width:month.mini?17:24;height:month.mini?16:21;radius:11
                    x:month.mini?(parent.width-width)/2:4;y:month.mini?0:3
                    color:cell.activeDay?Prefs.soft:"transparent"
                    border.color:host.key(cell.d)===host.key(host.now)?Prefs.focus:"transparent"
                    Text {anchors.centerIn:parent;text:cell.d.getDate();font.family:host.family;font.pixelSize:month.mini?10:13;color:!cell.inside?Prefs.muted:cell.weekend?cal.weekendInk:Prefs.ink;opacity:cell.inside?1:0.6}
                }
                Rectangle {
                    visible:month.mini && cell.items.length>0
                    anchors.horizontalCenter:parent.horizontalCenter;y:16;width:4;height:4;radius:2;color:Prefs.focus
                }
                Column {
                    visible:!month.mini;x:3;y:25;width:parent.width-6;spacing:2
                    Repeater {
                        model:month.mini?[]:cell.items.slice(0,cell.shown)
                        EventChip {width:parent.width;height:20}
                    }
                    Button {
                        visible:cell.items.length>cell.shown
                        width:parent.width;height:20;padding:0;flat:true
                        text:"+"+(cell.items.length-cell.shown)
                        onClicked:cal.openDay(cell.d)
                    }
                }
            }
        }
    }
    Component {
        id:monthView
        Flickable {
            contentWidth:width;contentHeight:Math.max(height,monthGrid.weeks*74+36);clip:true
            Month {id:monthGrid;width:parent.width;height:parent.height}
            ScrollBar.vertical:ScrollBar{}
        }
    }
    Component {
        id:yearView
        Flickable {
            id:year
            property int cols:width>900?4:width>660?3:2
            contentWidth:width;contentHeight:grid.height;clip:true
            Grid {
                id:grid;columns:year.cols;spacing:10
                Repeater {
                    model:12
                    Month {
                        m:index;mini:true
                        width:(year.width-10*(year.cols-1))/year.cols
                        height:Math.max(174,(year.height+10)/(12/year.cols)-10)
                    }
                }
            }
            ScrollBar.vertical:ScrollBar{}
        }
    }
    Component {
        id:timeView
        Item {
            id:timeGrid
            property int gutter:50
            property int columns:cal.mode===0?1:7
            property int hour:66
            property real span:(width-gutter-8)/columns
            function scrollToDay(){
                const records=cal.mode===0?cal.entries(cal.day):cal.weekEntries
                const timed=records.filter(r=>!r.allDay)
                const h=timed.length?Math.min(...timed.map(r=>parseInt(r.begin))):8
                times.contentY=Math.max(0,Math.min(times.contentHeight-times.height,(h-1)*hour))
            }
            Component.onCompleted: Qt.callLater(scrollToDay)
            Connections {target:cal;function onJump(){refresh.restart()} function onDayChanged(){refresh.restart()} function onModeChanged(){refresh.restart()}}
            Timer {id:refresh;interval:10;onTriggered:timeGrid.scrollToDay()}
            Row {
                x:cal.mode===0?0:timeGrid.gutter
                Repeater {
                    model:7
                    Button {
                        property date d:host.add(cal.monday,index)
                        width:cal.mode===0?timeGrid.width/7:timeGrid.span;height:34;padding:0
                        palette.buttonText:cal.weekend(d)?cal.weekendInk:Prefs.ink
                        text:cal.labels[index]+" "+d.getDate();font.family:host.family;font.pixelSize:width<80?11:14
                        background:Rectangle {radius:10;color:host.key(parent.d)===host.key(cal.day)?Prefs.soft:Prefs.panel}
                        onClicked:cal.openDay(d)
                    }
                }
            }
            ListView {
                id:allDay
                x:timeGrid.gutter;y:36;width:parent.width-x
                model:cal.schedule ? (cal.mode===0 ? cal.entries(cal.day) : cal.weekEntries).filter(r=>r.allDay) : []
                height:Math.min(count,2)*28;clip:true
                ScrollBar.vertical:ScrollBar{}
                delegate:Button {
                    required property var modelData
                    width:allDay.width-10;height:27;padding:3
                    text:(cal.mode===1?modelData.date+"   ":"")+"Весь день   ·   "+modelData.title
                    font.family:host.family
                    palette.buttonText:"#24242a"
                    background:Rectangle {radius:7;color:host.shade(parent.modelData)}
                    onClicked:host.editor.readEntry(modelData)
                }
            }
            Flickable {
                id:times;anchors.fill:parent;anchors.topMargin:40+allDay.height;clip:true
                contentHeight:24*timeGrid.hour+12;contentWidth:width
                ScrollBar.vertical:ScrollBar{}
                Repeater {
                    model:24
                    Item {
                        width:times.width;height:timeGrid.hour;y:index*height
                        Text {text:("0"+index).slice(-2)+":00";font.family:host.family;font.pixelSize: Prefs.px(12);color:Prefs.muted}
                        Rectangle {x:timeGrid.gutter;y:6;height:1;width:parent.width-x;color:Prefs.line}
                    }
                }
                Repeater {
                    model:timeGrid.columns
                    Item {
                        id:dayLane
                        required property int index
                        property date d:cal.mode===0?cal.day:host.add(cal.monday,index)
                        property var events:cal.entries(d).filter(r=>!r.allDay).sort((a,b)=>a.begin.localeCompare(b.begin))
                        function minute(r){return parseInt(r.begin)*60+parseInt(r.begin.slice(3))}
                        // Place reminders less than one chip apart in adjacent lanes.
                        property var layout:{
                            const result=[]
                            for(let i=0;i<events.length;){
                                let j=i+1
                                if(cal.schedule){
                                    let until=Math.max(minute(events[i])+20,host.minutes(events[i].finish))
                                    while(j<events.length && minute(events[j])<until){
                                        until=Math.max(until,minute(events[j])+20,host.minutes(events[j].finish))
                                        j++
                                    }
                                } else while(j<events.length && minute(events[j])-minute(events[j-1])<28) j++
                                for(let k=i;k<j;k++) result.push({item:events[k],n:j-i,col:k-i})
                                i=j
                            }
                            return result
                        }
                        x:timeGrid.gutter+index*width;width:timeGrid.span;height:times.contentHeight
                        Rectangle {anchors.fill:parent;visible:cal.weekend(dayLane.d);color:cal.weekendWash}
                        Rectangle {width:1;height:parent.height;color:Prefs.line}
                        MouseArea {
                            anchors.fill:parent
                            onDoubleClicked:mouse=>{
                                let minutes=Math.max(0,Math.min(1439,Math.floor((mouse.y-6)/timeGrid.hour*60)))
                                host.createEntry(dayLane.d,("0"+Math.floor(minutes/60)).slice(-2)+":"+("0"+minutes%60).slice(-2))
                            }
                        }
                        Repeater {
                            model:cal.schedule?dayLane.layout:[]
                            ScheduleBlock { host:cal.host; timeline:timeGrid; lane:dayLane }
                        }
                        Repeater {
                            model:cal.schedule?[]:dayLane.layout
                            EventChip {
                                record:modelData.item
                                width:Math.max(4,dayLane.width/modelData.n-4);height:29
                                x:2+modelData.col*dayLane.width/modelData.n
                                y:Math.min(dayLane.height-height,6+dayLane.minute(record)*timeGrid.hour/60)
                            }
                        }
                    }
                }
            }
        }
    }
}