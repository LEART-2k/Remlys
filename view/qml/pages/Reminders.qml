import QtQuick.Controls.impl as Impl
import "../components"
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../styles"

Item {
    id: page
    objectName: "remindersPage"
    Theme { id: theme }
    property var editor
    property string family
    property string heading
    property bool calendar: false
    property int tab: 0
    property int filter: 0
    property int order: 0
    property date now: new Date()
    property date selected: new Date()
    property var chosen: ({})
    property int pad: width < 700 ? 16 : 36
    readonly property var all: editor ? editor.records.filter(r=>r.kind===2) : []
    readonly property int count: all.filter(r=>!r.done).length
    readonly property var listRows: all.map(r=>r.nextDate?Object.assign({},r,{date:r.nextDate}):r)
    readonly property var rows: (calendar ? all : listRows).filter(r=>{
        if (filter===1 && !r.important || filter===2 && !r.repeatIndex) return false
        if (!tab) return true
        if (tab===3) return !!r.done
        return !r.done && (tab===1 ? (r.nextDate||r.date)===key(now) : time(r.nextDate?Object.assign({},r,{date:r.nextDate}):r)>=now.getTime())
    }).sort((a,b)=>order===2?a.title.localeCompare(b.title):(time(a)-time(b))*(order===1?-1:1))
    readonly property var buckets: {
        let map={}
        for(let r of rows) (map[r.date] || (map[r.date]=[])).push(r)
        return map
    }
    function key(d){return Qt.formatDate(d,"dd.MM.yyyy")}
    function add(d,n){return new Date(d.getFullYear(),d.getMonth(),d.getDate()+n,12)}
    function time(r){
        const p=r.date.split("."), t=r.begin.split(":")
        return new Date(+p[2],p[1]-1,+p[0],+t[0],+t[1],59,999).getTime()
    }
    function group(r){
        if(r.done) return 4
        if(time(r)<now.getTime()) return 0
        if(r.date===key(now)) return 1
        if(r.date===key(add(now,1))) return 2
        return 3
    }
    function shade(r){return ["#ffe2e2","#ffefcd","#ede4ff","#e1ecff","#def6e8"][group(r)]}
    function createEntry(d,h){
        const date=d || (calendar?selected:now)
        editor.start({kind:2,date:key(date),begin:h || (key(date)===key(now)?Qt.formatTime(now,"HH:mm"):"09:00")})
    }
    function saved(r,d){selected=d;tab=0;filter=0}
    function change(r,fields){
        editor.patch(r,fields)
    }
    function snooze(minutes){
        const d=minutes ? new Date(Date.now()+minutes*60000) : add(now,1)
        const t=minutes?Qt.formatTime(d,"HH:mm"):chosen.begin
        change(chosen,{date:key(d),begin:t,stamp:key(d)+"  "+t,done:false})
        selected=d
    }
    Timer { interval: 15000; running:page.visible; repeat:true; onTriggered:page.now=new Date() }
    onVisibleChanged: if(visible) now=new Date();else actions.close()

    component Tool: Button {
        id: tool
        property string glyph
        property bool active: false
        width:38;height:36
        display:AbstractButton.IconOnly
        icon.source:"../assets/icons/"+glyph+".svg"
        icon.width:19;icon.height:19
        hoverEnabled:true
        icon.color: Prefs.ink
        Hint {text: (filters.visible || sorting.visible) ? "" : parent.text}
        background:Glass { festive:true;

            radius:Prefs.liquid?18:10
            color:tool.active?Prefs.soft:Prefs.card;hot:tool.hovered&&!tool.active;pushed:tool.down
            border.color:tool.active||tool.visualFocus?Prefs.focus:Prefs.line
        }
    }
    Row {
        x:page.pad;y:25;spacing:12
        Text {text:"Напоминания";font.family:page.heading;font.bold:true;font.pixelSize:page.width<650?25:32;color:theme.ink}
        Rectangle {
            anchors.verticalCenter:parent.verticalCenter
            width:badge.width+22;height:28;radius:14;color:Prefs.panel
            Text {id:badge;color:Prefs.ink;anchors.centerIn:parent;text:page.count;font.family:page.family;font.bold:true;font.pixelSize: Prefs.px(15)}
        }
    }
    Row {
        anchors.right:parent.right;anchors.rightMargin:page.pad;y:27;spacing:8
        Tool {
            objectName:"exportReminders";glyph:"calendar";icon.source:"../assets/editorIcons/export.svg"
            text:"Экспорт списка напоминаний";enabled:page.all.length>0;opacity:enabled?1:.4
            onClicked:page.editor.exportRecord({title:"Напоминания",section:2,entries:page.all.slice().sort((a,b)=>page.time(a)-page.time(b)),filtered:page.rows})
        }
        Tool {objectName:"calendarToggle";glyph:"calendar";text:page.calendar?"К списку":"Календарь";active:page.calendar;onClicked:page.calendar=!page.calendar}
        Tool {
            glyph:"filter";objectName:"filterTool";text:"Фильтр";active:filters.visible || page.filter!==0;onClicked:filters.toggle()
            ChoiceMenu {
                id: filters
                options: ["Все записи", "Только важные", "С повтором"]
                selection: page.filter
                onPicked: value => page.filter = value
            }
        }
        Tool {
            objectName:"sortTool";glyph:"sort";text:"Сортировка";active:sorting.visible || page.order!==0;onClicked:sorting.toggle()
            ChoiceMenu {
                id: sorting
                options: ["Сначала ранние", "Сначала поздние", "По названию"]
                selection: page.order
                onPicked: value => page.order = value
            }
        }
    }
    SlidingTabs {
        x:page.pad;y:80;width:parent.width-2*x
        labels:["Все","Сегодня","Предстоящие","Выполненные"];current:page.tab;prefix:"remTab"
        onPicked:value=>{page.tab=value;if(value===1)page.selected=new Date()}
    }
    ReminderCalendar {
        id:planner;mode:Prefs.data.reminderView
        anchors.fill: parent
        anchors.margins:page.pad;anchors.topMargin:134;anchors.bottomMargin:20
        host: page
        opacity:page.calendar?1:0;visible:opacity>0;enabled:page.calendar
        Behavior on opacity { NumberAnimation {duration: Prefs.ms(160)} }
    }
    Flickable {
        id:list
        anchors.fill:planner
        contentWidth:width;contentHeight:groups.height
        clip:true;boundsBehavior:Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        opacity:page.calendar?0:1;visible:opacity>0;enabled:!page.calendar
        Behavior on opacity { NumberAnimation {duration: Prefs.ms(160)} }
        Column {
            id:groups;width:list.width-8;spacing:14
            Repeater {
                model:["Просроченные","Сегодня","Завтра","Позже","Выполненные"]
                Column {
                    id:section
                    required property string modelData
                    required property int index
                    property bool opened:true
                    property var items: page.rows.filter(r=>page.group(r)===index)
                    visible:items.length>0
                    width:groups.width;spacing:8
                    Button {
                        height:36;width:caption.width+12
                        onClicked:section.opened=!section.opened
                        background:Item{}
                        Row {
                            id:caption;spacing:10;anchors.verticalCenter:parent.verticalCenter
                            Impl.IconImage {source:"../assets/editorIcons/down.svg";color:Prefs.ink;sourceSize:Qt.size(16,16);anchors.verticalCenter:parent.verticalCenter;rotation:section.opened?0:-90}
                            Rectangle {width:10;height:10;radius:5;anchors.verticalCenter:parent.verticalCenter;color:["#ef5662","#e9a225","#9361ed","#669dee","#47bc80"][section.index]}
                            Text {text:section.modelData;font.family:page.heading;font.bold:true;font.pixelSize: Prefs.px(21);color:theme.ink}
                        }
                    }
                    Repeater {
                        model:section.opened?section.items:[]
                        Button {
                            id:line
                            required property var modelData
                            property var entry:modelData
                            width:section.width;height:width<650?108:72
                            hoverEnabled:true
                            onClicked:page.editor.readEntry(entry)
                            background:Glass { festive:true;
radius:14;border.color:theme.outline;color:Prefs.card;hot:line.hovered&&!more.hovered&&!done.hovered;pushed:line.down}
                            RowLayout {
                                anchors.fill:parent;anchors.margins:12;anchors.bottomMargin:line.width<650?53:12;spacing:9
                                Button {
                                    id:done
                                    objectName:"done"+line.entry.uid
                                    Accessible.name:line.entry.done?"Вернуть":"Выполнить"
                                    implicitWidth:24;implicitHeight:24
                                    text:line.entry.done?"✓":""
                                    onClicked:page.change(line.entry,{done:!line.entry.done})
                                    background:Rectangle {radius:12;color:line.entry.done?"#dcf7de":Prefs.card;border.color:done.hovered?"#8562d5":"#a5a5ac"}
                                }
                                ColumnLayout {
                                    Layout.fillWidth:true;spacing:2
                                    Text {Layout.fillWidth:true;text:line.entry.title;textFormat:Text.PlainText;elide:Text.ElideRight;font.family:page.family;font.weight:Font.DemiBold;font.pixelSize: Prefs.px(16);font.strikeout:!!line.entry.done;color:theme.ink}
                                    Text {Layout.fillWidth:true;text:(section.index===1||section.index===2?"":line.entry.date+"  ")+(line.entry.plain||"").replace(/\s+/g," ");visible:text.length>0;textFormat:Text.PlainText;elide:Text.ElideRight;font.family:page.family;color:Prefs.muted;font.pixelSize: Prefs.px(13)}
                                }

                                Image {visible:!!line.entry.repeatIndex;source:"../assets/editorIcons/repeat.svg";sourceSize.width:18;sourceSize.height:18}
                                Rectangle {
                                    implicitWidth:68;implicitHeight:28;radius:14;color:page.shade(line.entry)
                                    Text {anchors.centerIn:parent;text:line.entry.begin;font.family:page.family;font.pixelSize: Prefs.px(14);color:section.index===0?"#a1222c":Prefs.ink}
                                }
                                Item {Layout.preferredWidth:quick.width;visible:line.width>=650}
                                Button {
                                    id:more;objectName:"more"+line.entry.uid
                                    opacity:1
                                    implicitWidth:32;implicitHeight:32;icon.source:"../assets/editorIcons/dots.svg"
                                    Accessible.name:"Другие действия"
                                    background:Rectangle {radius:8;color:"transparent";HoverPlate {control:more}}
                                    icon.color:Prefs.ink
                                    onClicked:{
                                        if(actions.visible && actions.parent===more){actions.close();return}
                                        actions.close()
                                        page.chosen=line.entry
                                        actions.parent=more
                                        actions.defer=false
                                        actions.open()
                                    }
                                }
                            }
                            NoteActions {
                                id:quick;entry:line.entry;editor:page.editor
                                anchors.right:parent.right;anchors.rightMargin:line.width<650?14:53
                                y:line.width<650?line.height-height-12:(line.height-height)/2
                            }
                        }
                    }
                }
            }
        }
        Column {
            visible:!page.rows.length
            anchors.horizontalCenter:parent.horizontalCenter
            y:Math.max(0,(list.height-height)/2);spacing:12
            AnimatedImage {
                objectName:"emptyReminderCat"
                anchors.horizontalCenter:parent.horizontalCenter
                width:126;height:115
                source:visible ? (Prefs.winter ? "../assets/gifs/winter/dream.gif" : "../assets/gifs/dream.gif") : ""
                playing:visible && Prefs.data.animations
                fillMode:Image.PreserveAspectFit
            }
            Text {anchors.horizontalCenter:parent.horizontalCenter;color:Prefs.ink;text:page.all.length?"Нет подходящих напоминаний":"Пока можно расслабиться";font.family:page.heading;font.bold:true;font.pixelSize: Prefs.px(22)}
            Text {anchors.horizontalCenter:parent.horizontalCenter;text:page.all.length?"Попробуй изменить фильтры":"Нажми «Создать…», чтобы добавить напоминание";color:Prefs.muted;font.family:page.family;font.pixelSize: Prefs.px(14)}
        }
    }
    Popup {
        id:actions
        objectName:"reminderActions"
        property bool defer:false
        width:Math.max(238,Prefs.px(238))
        height:items.implicitHeight+16
        margins:8;padding:8;focus:true;modal:false
        closePolicy:Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        x:parent ? parent.width-width : 0
        y:parent && Overlay.overlay && parent.mapToItem(Overlay.overlay,0,parent.height).y+height+14>Overlay.overlay.height ? -height-5 : (parent?parent.height+5:0)
        background:Glass {radius:18;color:Prefs.card;border.color:Prefs.line}
        enter:Transition {NumberAnimation{property:"opacity";from:0;to:1;duration:Prefs.ms(150)}}
        contentItem:Column {
            id:items;spacing:2
            Repeater {
                model:actions.defer?["Назад","На 10 минут","На час","До завтра"]:["Редактировать","Отложить",page.chosen.important?"Снять отметку":"Отметить важным","Дублировать","Удалить"]
                Button {
                    id:option
                    required property int index
                    required property string modelData
                    objectName:(actions.defer?"delayAction":"reminderAction")+index
                    text:modelData
                    width:actions.availableWidth;height:40;hoverEnabled:true
                    leftPadding:12;spacing:10
                    icon.source:"../assets/editorIcons/"+(actions.defer?(index?"clock":"undo"):["edit","clock","star","copy","trash"][index])+".svg"
                    icon.width:17;icon.height:17
                    icon.color:!actions.defer && index===4?(Prefs.dark?"#ff929c":"#b82737"):Prefs.ink
                    contentItem:Row {
                        spacing:10
                        Impl.IconImage {anchors.verticalCenter:parent.verticalCenter;source:option.icon.source;sourceSize:Qt.size(17,17);color:option.icon.color}
                        Text {anchors.verticalCenter:parent.verticalCenter;text:option.text;color:option.icon.color;font.family:Prefs.body;font.pixelSize:Prefs.px(14)}
                    }
                    background:Rectangle {radius:12;color:option.visualFocus?Prefs.soft:"transparent";HoverPlate {control:option}}
                    onClicked:{
                        if(actions.defer){
                            if(index===0){actions.defer=false;return}
                            actions.close()
                            page.snooze([0,10,60,0][index])
                            return
                        }
                        if(index===1){actions.defer=true;return}
                        actions.close()
                        if(index===0)page.editor.start(page.chosen)
                        if(index===2)page.change(page.chosen,{important:!page.chosen.important})
                        if(index===3){
                            page.editor.duplicate(page.chosen)
                        }
                        if(index===4){
                            if(Prefs.data.confirmDelete)confirm.open()
                            else page.editor.moveToTrash(page.chosen.uid)
                        }
                    }
                }
            }
        }
    }
    RemlysDialog {
        id:confirm;anchors.centerIn:parent;modal:true;title:"Удалить напоминание?"
        acceptLabel:"Удалить";acceptName:"deleteReminder";danger:true
        onAccepted:page.editor.moveToTrash(page.chosen.uid)
    }
}
