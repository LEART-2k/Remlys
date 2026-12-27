import QtQuick.Controls.impl as Impl
import "../styles"
import QtQuick
import QtQuick.Controls.Basic

Popup {
    id: finder
    objectName: "globalSearch"
    property Item page
    property Item home
    property Item sidebar
    property Item editor
    property string family
    property int section: 0
    property var history: []
    property var pending: null
    readonly property string query: input.text.trim().toLowerCase()
    property bool dismissed: false
    readonly property bool specialTerm: Prefs.isShortcut(query)
    readonly property bool showCard: visible && specialTerm && !dismissed && section === 0
    onShowCardChanged: if(showCard) Prefs.data.extraPalette=true
    onQueryChanged: dismissed=false
    function showResults() {
        dismissed=true
        input.forceActiveFocus()
    }
    readonly property var matches: editor ? editor.records.filter(r =>
        (!section || r.kind === section-1) && (!query || searchable(r).toLowerCase().includes(query))
    ).sort((a,b)=>(b.recentAt||0)-(a.recentAt||0)) : []
    function searchable(r) {
        return [r.title,r.plain,r.location,r.date,r.stamp].filter(Boolean).join("\n")
    }
    function marked(value) {
        let str=String(value||"").replace(/\s+/g," ")
        function esc(s) {return s.replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;")}
        let i=query ? str.toLowerCase().indexOf(query) : -1
        if(i<0) return esc(str)
        return (i>21?"…":"")+esc(str.slice(Math.max(0,i-21),i))+
            '<span style="background-color:#e4dcff;color:#282431">'+esc(str.slice(i,i+query.length))+'</span>'+esc(str.slice(i+query.length))
    }
    function preview(r) {
        let pieces=[r.plain,r.location,r.date,r.stamp].filter(Boolean)
        return pieces.find(s=>s.toLowerCase().includes(query)) || pieces[0] || ""
    }
    function launch() {
        if(editor.visible || visible) return
        section=0
        pending=null
        input.clear()
        open()
        input.forceActiveFocus()
    }
    function choose(r) {
        if(!r) return
        if(query && !specialTerm && Prefs.data.keepHistory) history=[input.text.trim()].concat(history.filter(s=>s.toLowerCase()!==query)).slice(0,3)
        pending=r
        close()
    }
    Connections {target:finder.home;function onSearchRequested(query){finder.launch()}}
    Connections {target:finder.sidebar;function onSearchRequested(){finder.launch()}}
    Shortcut {
        sequence:Prefs.searchKey
        enabled:!Prefs.tourVisible && finder.editor && !finder.editor.visible
        onActivated: if(finder.visible){input.forceActiveFocus();input.selectAll()}else finder.launch()
    }
    parent:Overlay.overlay
    anchors.centerIn:parent
    width:Math.min(716,page.width-32)
    height:Math.min(534,page.height-36)
    padding:22
    modal:true;focus:true;dim:true
    closePolicy:Popup.CloseOnEscape|Popup.CloseOnPressOutside
    onClosed:{
        let item=pending
        pending=null
        if(item) editor.openEntry(item)
    }
    onMatchesChanged: if(results) { results.currentIndex=matches.length?0:-1; results.positionViewAtBeginning() }
    Overlay.modal:Item {
        FrozenBackdrop {
            anchors.fill: parent
            sourceItem: finder.page
            followOpening:true
        }
        Rectangle {anchors.fill:parent;color:"#4731313a"}
    }
    background:Glass { festive:true; 

        color:Prefs.card;radius:22
        Repeater {
            model:16
            Rectangle {z:-1;anchors.centerIn:parent;anchors.verticalCenterOffset:5;width:parent.width+index*2;height:parent.height+index*2;radius:22+index;color:"#02181833"}
        }
    }
    enter:Transition {
        NumberAnimation {property:"opacity";from:0;to:1;duration: Prefs.ms(140)}
        NumberAnimation {property:"scale";from:0.96;to:1;duration: Prefs.ms(170);easing.type:Easing.OutCubic}
    }
    exit:Transition {NumberAnimation{property:"opacity";to:0;duration: Prefs.ms(100)}}
    contentItem:Item {
        TextField {
            id:input
            objectName:"globalQuery"
            width:parent.width;height:50;leftPadding:48;rightPadding:88
            font.family:finder.family;font.pixelSize: Prefs.px(17);color:Prefs.ink
            placeholderText:"Поиск по всем разделам"
            background:Glass { festive:true;
                radius:Prefs.liquid?24:12
                tint:Prefs.liquid?Prefs.glass:Prefs.panel
                border.color:input.activeFocus?Prefs.focus:Prefs.line
            }
            Impl.IconImage {color:Prefs.muted;source:"../assets/icons/search.svg";width:20;height:20;x:16;y:15;opacity:0.7}
            ToolButton {background:Rectangle {radius:7;color:"transparent";HoverPlate {}} visible:input.length>0;x:parent.width-85;y:9;width:32;height:32;text:"×";font.pixelSize: Prefs.px(19);onClicked:{input.clear();input.forceActiveFocus()}}
            ToolButton {background:Rectangle {radius:7;color:Prefs.card;border.color:Prefs.line} x:parent.width-49;y:9;width:42;height:32;text:"Esc";onClicked:finder.close()}
            Keys.onDownPressed:if(results.currentIndex<results.count-1) results.incrementCurrentIndex()
            Keys.onUpPressed:if(results.currentIndex>0) results.decrementCurrentIndex()
            onAccepted:if(finder.showCard) finder.showResults();else finder.choose(finder.matches[results.currentIndex])
        }
        SlidingTabs {
            id:filters;width:parent.width;y:65
            labels:["Все","Заметки","Расписание","Напоминания"];current:finder.section;prefix:"filter"
            onPicked:value=>{finder.section=value;input.forceActiveFocus()}
        }
        Column {
            id:past
            width:parent.width;y:filters.y+filters.height+12
            visible:!finder.query && !finder.section && finder.history.length>0 && parent.height>370
            Repeater {
                model:finder.history
                Item {
                    required property string modelData
                    required property int index
                    width:past.width;height:33
                    Button {
                        width:parent.width-40;height:33;flat:true
                        contentItem: Text {text:"↶   "+parent.parent.modelData;textFormat:Text.PlainText;elide:Text.ElideRight;font.family:finder.family;color:Prefs.muted;verticalAlignment:Text.AlignVCenter}
                        onClicked:{input.text=parent.modelData;input.forceActiveFocus()}
                    }
                    ToolButton {anchors.right:parent.right;height:33;width:33;text:"×";onClicked:finder.history=finder.history.filter(s=>s!==parent.modelData)}
                }
            }
        }
        Loader {
            active: finder.showCard
            anchors.horizontalCenter: parent.horizontalCenter
            y: filters.y + filters.height + 16
            width: parent.width
            height: parent.height - y
            sourceComponent: Item {
                Column {
                    anchors.centerIn: parent
                    spacing: 12
                    Loader {sourceComponent: Prefs.illustration;width:184;height:184;anchors.horizontalCenter:parent.horizontalCenter}
                    Item {width:10;height:3}
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.family: Prefs.title
                        font.bold: true
                        font.pixelSize: Prefs.px(24)
                        text: decodeURIComponent(Qt.atob("JUQwJTk4JUQxJTgxJUQwJUJBJUQwJUIwJUQwJUJCJTIwJUQwJUJDJUQwJUI1JUQwJUJEJUQxJThGJTJDJTIwRGFybGluZyUzRiUyMCVFMiU5OSVBMQ=="))
                        color: Prefs.ink
                    }
                    Button {
                        objectName: "returnToResults"
                        id: back
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "К результатам поиска"
                        font.family: finder.family
                        font.pixelSize: Prefs.px(13)
                        horizontalPadding: 16
                        height: 34
                        palette.buttonText: Prefs.ink
                        background: Rectangle {
                            color:back.visualFocus?Prefs.soft:Prefs.panel
                            HoverPlate {control:back}
                            border.color: Prefs.line
                            radius: 17
                        }
                        onClicked: finder.showResults()
                    }
                }
            }
        }
        Text {
            id:summary
            visible: !finder.showCard
            x:6;y:past.y+(past.visible?past.height:0)+10
            text:(finder.query?"Результаты":"Последние записи")+"  ·  "+results.count
            font.family:finder.family;font.pixelSize: Prefs.px(14);color:Prefs.muted
        }
        ListView {
            id:results
            visible: !finder.showCard
            objectName:"globalResults"
            y:summary.y+summary.height+10;width:parent.width;height:Math.max(0,parent.height-y)
            spacing:Prefs.liquid?12:0;topMargin:Prefs.liquid?8:0;bottomMargin:topMargin
            clip:true;model:finder.matches;boundsBehavior:Flickable.StopAtBounds
            ScrollBar.vertical:ScrollBar {}
            Text {anchors.centerIn:parent;visible:!results.count;text:finder.query?"Ничего не найдено":"В этом разделе пока нет записей";font.family:finder.family;color:Prefs.muted}
            delegate:ItemDelegate {
                id:entry
                required property int index
                required property var modelData
                objectName:"result"+index
                anchors.horizontalCenter:parent.horizontalCenter
                width:results.width-(Prefs.liquid?20:0);height:78;hoverEnabled:true
                onClicked:finder.choose(modelData)
                background:Glass { festive:true;
                    trimVariant:entry.index;radius:Prefs.liquid?19:12
                    hot:entry.hovered
                    tint:entry.visualFocus?Prefs.soft:Prefs.liquid?Prefs.glass:entry.ListView.isCurrentItem?Prefs.panel:Prefs.card
                    border.color:Prefs.liquid && entry.ListView.isCurrentItem?Prefs.focus:"transparent"
                    pushed:entry.down
                }
                Rectangle {
                    x:14;y:19;width:40;height:40;radius:11
                    color:["#eee9ff","#e6effc","#fff0de"][entry.modelData.kind]
                    Image {anchors.centerIn:parent;width:20;height:20;source:"../assets/icons/"+["notes","calendar","bell"][entry.modelData.kind]+".svg"}
                }
                Text {
                    id:when
                    anchors.right:parent.right;anchors.rightMargin:17;y:19;width:Math.min(implicitWidth,parent.width*0.35)
                    text:entry.modelData.stamp||"";textFormat:Text.PlainText;elide:Text.ElideRight
                    font.family:finder.family;font.pixelSize: Prefs.px(13);color:Prefs.muted
                }
                Text {
                    x:69;y:15;width:Math.max(0,when.x-x-12)
                    text:finder.marked(entry.modelData.title);textFormat:Text.RichText;clip:true;wrapMode:Text.NoWrap
                    font.family:finder.family;font.pixelSize: Prefs.px(16);font.weight:Font.Medium;color:Prefs.ink
                }
                Text {
                    x:69;y:42;width:parent.width-x-18
                    text:finder.marked(finder.preview(entry.modelData));textFormat:Text.RichText;clip:true;wrapMode:Text.NoWrap
                    font.family:finder.family;font.pixelSize: Prefs.px(14);color:Prefs.muted
                }
                Rectangle {visible:!Prefs.liquid && !entry.ListView.isCurrentItem;anchors.bottom:parent.bottom;x:12;width:parent.width-24;height:1;color:"#ededf1"}
            }
        }
    }
}
