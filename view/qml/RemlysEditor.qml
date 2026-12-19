import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs

FocusScope {
    id: root
    objectName: "editorOverlay"
    property var nav
    property var home
    property var search
    property string family
    property string heading
    property bool showing: false
    opacity: showing ? 1 : 0
    visible: showing || opacity > 0
    Behavior on opacity { NumberAnimation { duration: 160 } }
    readonly property var notesBackend: typeof notesViewModel !== "undefined" ? notesViewModel : null
    property var otherRecords: []
    readonly property var records: notesBackend ? notesBackend.notes.concat(otherRecords) : otherRecords
    readonly property int noteCount: records.filter(r=>r.kind===0).length
    signal saveRequested(var entry)
    property int kind: 0
    property string uid: ""
    property int originalKind: 0
    property bool ruled: true
    property string tint
    property var files: []
    property var removedIds: []
    property bool fileLoadFailed: false
    property string message
    property string tool: ""
    readonly property var types: ["Заметка","Расписание","Напоминание"]
    readonly property var glyphs: ["notes","calendar","bell"]
    readonly property string plain: body.text.length ? body.getText(0,body.length).replace(/\u2029/g,"\n") : ""
    readonly property int words: (plain.match(/[^\s☐☑•]+/g)||[]).length
    function countLabel(n) {
        return n+" "+(n%100>=11 && n%100<=14 ? "слов" : n%10===1 ? "слово" : n%10>=2 && n%10<=4 ? "слова" : "слов")
    }
    Connections {
        target: root.home
        function onCreateRequested() { root.start(null) }
    }
    function start(item) {
        if (showing) return
        pendingFormat = false
        let r=item||{}
        uid = r.uid || ""
        kind = r.kind || 0
        originalKind = kind
        titleField.text=r.title||""
        // Новый документ не должен наследовать шрифт предыдущей заметки.
        body.clear()
        body.text=r.html||r.plain||""
        let loadedFiles = r.files || []
        if (kind === 0 && uid && notesBackend && typeof notesBackend.list_files === "function") {
            const result = notesBackend.list_files(uid)
            if (result && !result.error)
                loadedFiles = result.files
            else
                loadedFiles = null
        }
        tint=r.tint||"#b5a6f0"
        dateField.text=r.date||Qt.formatDate(new Date(),"dd.MM.yyyy")
        begin.text=r.begin||"17:00"
        finish.text=r.finish||"18:00"
        allDay.checked=!!r.allDay
        repeatBox.currentIndex=r.repeatIndex||0
        place.text=r.location||""
        alarm.currentIndex=r.alarmIndex||0
        pinned=r.pinned||false
        removedIds = []
        fileLoadFailed = loadedFiles === null
        files = loadedFiles || []
        message = fileLoadFailed ? "Не удалось загрузить вложения. Открой заметку ещё раз." : ""
        showing=true
        if (body.length) {
            body.cursorPosition = body.length
            body.cursorPosition = 0
        }
        titleField.forceActiveFocus()
    }
    function closeEditor() {
        options.close()
        showing=false
        nav.forceActiveFocus()
    }
    function deleteNote() {
        if (!confirmDelete.visible || !uid || originalKind !== 0 || kind !== 0 || !notesBackend)
            return

        const error = notesBackend.delete_note(uid)
        confirmDelete.close()
        if (error !== "") {
            message = error || "Не удалось удалить заметку"
            return
        }
        closeEditor()
    }

    function save() {
        if (uid && kind !== originalKind) {
            message = "Изменение типа сохранённой записи пока недоступно"
            return
        }
        if (kind === 0 && !notesBackend) {
            message = "Для сохранения заметок запусти Remlys через main.py"
            return
        }
        if (kind === 0 && (fileLoadFailed || typeof notesBackend.list_files !== "function")) {
            message = "Вложения не загружены. Проверь подключение Python."
            return
        }
        let key=titleField.text.trim()
        if (!key && !plain.trim() && !files.length) { message="Добавь заголовок, текст или файл";return }
        let d=Date.fromLocaleDateString(Qt.locale("ru_RU"), dateField.text, "dd.MM.yyyy")
        if (kind && (isNaN(d.getTime()) || d.getFullYear()<1000)) {message="Проверь дату";showTool("calendar");return}
        let day=kind===1 && allDay.checked
        let valid=/^([01]\d|2[0-3]):[0-5]\d$/
        if (kind && !day && (!valid.test(begin.text) || (kind===1 && (!valid.test(finish.text)||finish.text<=begin.text)))) {
            message="Проверь начало и конец";showTool("clock");return
        }
        let entry={uid:uid,kind:kind,title:key||plain.trim().slice(0,60)||"Без названия",
            html:body.text,plain:plain,files:files,removedIds:removedIds,tint:tint,pinned:!kind&&pinned,
            date:kind?dateField.text:"",begin:kind&&!day?begin.text:"",finish:kind===1&&!day?finish.text:"",
            allDay:day,repeatIndex:kind?repeatBox.currentIndex:0,location:kind===1?place.text:"",
            alarmIndex:kind===1?alarm.currentIndex:0,
            stamp:kind?dateField.text+"  "+(day?"Весь день":begin.text+(kind===1?" – "+finish.text:"")):"Сегодня"}
        if (kind === 0) {
            const error = notesBackend.save_note(entry)
            if (error !== "") {
                message = error || "Не удалось сохранить заметку"
                return
            }
        } else {
            // До подключения расписания и напоминаний к SQLite храним их в памяти.
            entry.uid = uid || String(Date.now())
            otherRecords = [entry].concat(otherRecords.filter(r => r.uid !== entry.uid))
        }
        saveRequested(entry)
        search.clear()
        nav.currentIndex=kind
        closeEditor()
    }
    property bool pinned: false
    function showTool(name) {
        if (name==="plus") { picker.open();return }
        if (name==="pin") {pinned=!pinned;return}
        tool=name
        options.open()
    }
    // Без выделения сохраняем стиль ввода, не форматируя слово под курсором.
    property bool pendingFormat: false
    property int pendingStart: 0
    property int pendingLength: 0
    property bool nextBold: false
    property bool nextItalic: false
    readonly property bool boldOn: pendingFormat ? nextBold : body.cursorSelection.font.bold
    readonly property bool italicOn: pendingFormat ? nextItalic : body.cursorSelection.font.italic
    readonly property bool canFormat: showing && body.activeFocus && !options.visible
                                      && !picker.visible && !confirmDelete.visible

    function armFormat(bold, italic) {
        pendingStart = body.cursorPosition
        pendingLength = body.length
        nextBold = bold
        nextItalic = italic
        pendingFormat = true
    }

    function toggleStyle(name) {
        if (body.selectionStart !== body.selectionEnd) {
            pendingFormat = false
            styleSelection(name)
            return
        }
        armFormat(name === "bold" ? !boldOn : boldOn,
                  name === "italic" ? !italicOn : italicOn)
    }

    function styleSelection(name) {
        const first = body.selectionStart
        const last = body.selectionEnd
        const backwards = body.cursorPosition === first
        // Участки с разными шрифтами правим раздельно, сохраняя второй стиль.
        const runs = []
        let allOn = true
        const text = body.getText(first, last)
        const html = body.getFormattedText(first, last)
        const mixed = html.includes("<span") &&
                      !/<!--StartFragment--><span[^>]*>[^<]*<\/span><!--EndFragment-->/.test(html)
        for (let i = first; i < last;) {
            const step = text.codePointAt(i - first) > 0xffff ? 2 : 1
            const end = mixed ? Math.min(last, i + step) : last
            body.select(i, end)
            const f = body.cursorSelection.font
            const bold = f.bold
            const italic = f.italic
            const prev = runs[runs.length - 1]
            if (prev && prev.bold === bold && prev.italic === italic)
                prev.end = end
            else
                runs.push({start:i, end:end, bold:bold, italic:italic})
            if (!(name === "bold" ? bold : italic))
                allOn = false
            i = end
        }
        for (const run of runs) {
            if (run[name] === !allOn)
                continue
            body.select(run.start, run.end)
            if (name === "bold")
                body.cursorSelection.font.bold = !allOn
            else
                body.cursorSelection.font.italic = !allOn
        }
        body.select(backwards ? last : first, backwards ? first : last)
    }

    // Составной ввод и вставка из буфера могут пройти мимо обработчика клавиш.
    function finishInput() {
        const added = body.length - pendingLength
        const start = pendingStart, end = start + added
        pendingFormat = false
        if (added <= 0 || body.cursorPosition !== end || body.selectionStart !== body.selectionEnd)
            return
        body.select(start, end)
        let font = body.cursorSelection.font
        font.bold = nextBold
        font.italic = nextItalic
        body.cursorSelection.font = font
        body.cursorPosition = end
    }

    function handleTyping(event) {
        if (body.selectionStart !== body.selectionEnd)
            return
        if (event.matches(StandardKey.Undo) || event.matches(StandardKey.Redo)) {
            pendingFormat = false
            return
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter ||
            event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) {
            const bold = boldOn, italic = italicOn
            pendingFormat = false
            Qt.callLater(function() {
                if (root.canFormat && body.selectionStart === body.selectionEnd &&
                        (bold !== root.boldOn || italic !== root.italicOn))
                    root.armFormat(bold, italic)
            })
            return
        }
        if (!pendingFormat || !event.text || body.inputMethodComposing || /[\u0000-\u001f\u007f]/.test(event.text)
                || (event.modifiers & Qt.MetaModifier)
                || ((event.modifiers & Qt.ControlModifier) && !(event.modifiers & Qt.AltModifier)))
            return
        // Первый символ задаёт стиль. Дальше Qt наследует его при обычном вводе.
        const escaped = event.text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        const css = "white-space:pre; font-weight:" + (nextBold ? 700 : 400)
                  + "; font-style:" + (nextItalic ? "italic" : "normal")
        event.accepted = true
        pendingFormat = false
        body.insert(body.cursorPosition, '<span style="' + css + '">' + escaped + '</span>')
    }

    Shortcut { sequence: "Ctrl+B"; enabled: root.canFormat; onActivated: root.formatText("bold") }
    Shortcut { sequence: "Ctrl+I"; enabled: root.canFormat; onActivated: root.formatText("italic") }

    function formatText(name) {
        body.forceActiveFocus()
        if (name === "bold" || name === "italic")
            toggleStyle(name)
        else {
            let pos=body.selectionStart
            let start=body.getText(0,pos).replace(/\u2029/g,"\n").lastIndexOf("\n")+1
            let old=body.getText(start,Math.min(body.length,start+2))
            let mark=name==="list"?"• ":"☐ "
            if (old==="☐ " || old==="☑ " || old==="• ") body.remove(start,start+2)
            if (mark==="☐ " && old==="☐ ") body.insert(start,"☑ ")
            else if (old!==mark && !(mark==="☐ " && old==="☑ ")) body.insert(start,mark)
        }
    }
    function addFiles(urls) {
        const updated = files.slice()
        for (const url of urls) {
            const source = url.toString()
            if (!updated.some(file => file.url === source)) {
                updated.push({id: "", url: source, name: decodeURIComponent(source.split("/").pop())})
            }
        }
        files = updated
        message = ""
    }
    function removeFile(index) {
        const file = files[index]
        if (file.id)
            removedIds = removedIds.concat([file.id])
        files = files.filter((f, i) => i !== index)
    }
    FileDialog {
        id: picker
        fileMode: FileDialog.OpenFiles
        onAccepted: root.addFiles(selectedFiles)
    }
    Shortcut { sequence: "Escape"; enabled: root.showing && !options.visible && !picker.visible && !confirmDelete.visible; onActivated: root.closeEditor() }
    Shortcut { sequence: "Ctrl+S"; enabled: root.showing && !options.visible && !picker.visible && !confirmDelete.visible; onActivated: root.save() }
    Rectangle { anchors.fill: parent; color: "#52303140" }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel=>wheel.accepted=true }
    component Btn: Button {
        id: b
        property string hint: ""
        property string symbol: ""
        property bool active: false
        property bool dark: false
        property bool chip: false
        height: 40; width: text ? implicitWidth : 40
        padding: 10; horizontalPadding: text ? 15 : 8
        font.family: root.family; font.pixelSize: 14
        icon.source: symbol ? "editorIcons/"+symbol+".svg" : ""
        icon.width: text ? 17 : 20; icon.height: text ? 17 : 20
        icon.color: dark?"white":"#27272e"
        palette.buttonText: dark?"white":"#27272e"
        opacity: enabled?1:0.36
        hoverEnabled: true
        Accessible.name: hint || text
        ToolTip.text: hint
        ToolTip.visible: hovered && !!hint
        ToolTip.delay: 420
        background: Rectangle {
            radius: b.chip?height/2:12
            color: b.dark?(b.hovered?"#393940":"#222226"):b.down?"#ddd9ef":b.active?"#ece8ff":b.hovered?"#eaeaf0":b.chip?"#f5f5f7":"transparent"
            border.color: b.visualFocus?"#9586da":"transparent"
        }
    }
    component Field: TextField {
        font.family: root.family; font.pixelSize: 15
        height: 40; width: 145
        background: Rectangle {radius: 10; color:"#f6f6f9";border.color:parent.activeFocus?"#b5a6f0":"#ebebef"}
    }
    component Pill: Rectangle {
        width: 60; radius: width/2; color:"white";border.color:"#e0e0e7"
        Repeater {
            model: 8
            Rectangle {z:-1;anchors.centerIn:parent; anchors.verticalCenterOffset:3;width:parent.width+index*2;height:parent.height+index*2;radius:width/2;color:"#03181833"}
        }
    }
    Rectangle {
        id: sheet
        objectName: "noteEditorWindow"
        anchors.centerIn: parent
        width: parent.width - Math.min(parent.width*0.143,Math.max(16,parent.width-820))
        height: parent.height - Math.min(parent.height*0.12,Math.max(16,parent.height-660))
        radius: 24; color:"white"
        scale: root.showing?1:0.975
        Behavior on scale {NumberAnimation { duration:180; easing.type:Easing.OutCubic }}
        readonly property int pad: width<750?16:34
        readonly property bool small: height<670
        TextField {
            id: titleField
            objectName: "noteTitleInput"
            anchors.left:parent.left; anchors.leftMargin:sheet.pad; anchors.right:actions.left; anchors.rightMargin:10
            y:sheet.small?5:15; height:58
            padding:0; background:null
            placeholderText:"Заголовок"; color:"#222228"
            font.family:root.heading; font.bold:true; font.pixelSize:sheet.width<800?24:32
            onAccepted:body.forceActiveFocus()
        }
        Row {
            id:actions
            anchors.right:parent.right; anchors.rightMargin:sheet.pad
            y:sheet.small?14:24; spacing:5
            Text { visible:sheet.width>780; text:root.uid?"Редактирование   ":"●  Черновик   ";color:"#797984";font.family:root.family;font.pixelSize:14;anchors.verticalCenter:parent.verticalCenter }
            Btn {symbol:"undo";hint:"Отменить";enabled:body.canUndo;onClicked:{root.pendingFormat=false;body.undo()}}
            Btn {symbol:"redo";hint:"Повторить";enabled:body.canRedo;onClicked:{root.pendingFormat=false;body.redo()}}
            Btn {objectName:"ruling";symbol:"ruled";hint:"Разлиновка";active:root.ruled;onClicked:root.ruled=!root.ruled}
            Btn {
                objectName: "deleteNoteButton"
                visible: root.uid.length > 0 && root.kind === 0 && root.originalKind === 0 && !!root.notesBackend
                text: "Удалить"
                palette.buttonText: "#ac3434"
                onClicked: confirmDelete.open()
            }
            Btn {objectName:"closeButton";text:"×";width:40;font.pixelSize:23;chip:true;hint:"Закрыть без сохранения";onClicked:root.closeEditor()}
        }
        Rectangle {id:rule;y:sheet.small?68:88;width:parent.width;height:1;color:"#e6e6ec"}
        Flow {
            id:meta
            x:sheet.pad; y:rule.y+(sheet.small?10:20); width:parent.width-2*x; spacing:7
            Btn {objectName:"typeButton";chip:true;active:true;symbol:root.glyphs[root.kind];text:root.types[root.kind]+"  ⌄";onClicked:root.showTool("type")}
            Btn {visible:root.kind!==0;chip:true;symbol:"calendar";text:dateField.text;onClicked:root.showTool("calendar")}
            Btn {visible:root.kind!==0;chip:true;symbol:"clock";text:root.kind===1&&allDay.checked?"Весь день":begin.text+(root.kind===1?" – "+finish.text:"");onClicked:root.showTool("clock")}
            Btn {visible:root.kind!==0;chip:true;symbol:"repeat";text:repeatBox.currentText;onClicked:root.showTool("repeat")}
            Btn {visible:root.kind===0 && root.pinned;chip:true;symbol:"pin";text:"Закреплено";onClicked:root.pinned=false}
        }
        Row {
            id:extra
            x:sheet.pad; y:meta.y+meta.height+4
            visible:root.kind===1
            Btn {symbol:"place";width:Math.min(implicitWidth,sheet.width*0.45);text:place.text||"Место";onClicked:root.showTool("place")}
            Btn {symbol:"bell";text:alarm.currentText;onClicked:root.showTool("bell")}
        }
        readonly property real topY: extra.y+(extra.visible?44:0)+(small?4:12)
        readonly property int foot: height-(small?38:54)
        readonly property var tools: root.kind===0?["pin","color"]:root.kind===1?["calendar","clock","repeat","place","bell","color"]:["calendar","clock","repeat","color"]
        readonly property var tips: ({"bold":"Жирный","italic":"Курсив","list":"Маркер строки","checklist":"Флажок строки","pin":"Закрепить","color":"Цвет","calendar":"Дата","clock":"Время","repeat":"Повтор","place":"Место","bell":"Напомнить"})
        readonly property real step: Math.min(46,Math.max(34,Math.floor((foot-topY-64)/(4+tools.length))))
        Flickable {
            id:rail
            x:sheet.width<750?0:10;y:sheet.topY-10;width:86
            height:sheet.foot-y-25;clip:true
            contentHeight:Math.max(height, (4+sheet.tools.length)*sheet.step+50)
            boundsBehavior:Flickable.StopAtBounds
            Pill {
                x:13;y:10;height:4*sheet.step+12
                Column {
                    anchors.centerIn:parent
                    Repeater {
                        model:["bold","italic","list","checklist"]
                        Btn {
                            required property string modelData
                            objectName:modelData
                            symbol:modelData;hint:sheet.tips[modelData];width:42;height:sheet.step
                            focusPolicy:Qt.NoFocus
                            active: modelData === "bold" ? root.boldOn : modelData === "italic" ? root.italicOn : false
                            onClicked:root.formatText(modelData)
                        }
                    }
                }
            }
            Pill {
                x:13;y:rail.contentHeight-height+38;height:sheet.tools.length*sheet.step+55
                Column {
                    x:9;y:6
                    Repeater {
                        model:sheet.tools
                        Btn {
                            required property string modelData
                            objectName:"tool_"+modelData
                            symbol:modelData==="color"?"":modelData
                            hint:sheet.tips[modelData];width:42;height:sheet.step
                            active:modelData==="pin" && root.pinned
                            Rectangle {visible:parent.modelData==="color";anchors.centerIn:parent;width:20;height:20;radius:10;color:root.tint||"#b5a6f0"}
                            onClicked:root.showTool(modelData)
                        }
                    }
                }
            }
        }
        Rectangle {
            x:rail.x+13;y:sheet.foot-26;width:60;height:56;radius:28;topLeftRadius:0;topRightRadius:0;color:"white";border.color:"#e0e0e7"
            Rectangle {width:58;height:26;x:1;color:"white"}
            Rectangle {x:14;y:0;width:32;height:1;color:"#e6e6eb"}
            Btn {objectName:"attachments";x:8;y:4;width:44;height:44;symbol:"plus";dark:true;chip:true;hint:"Прикрепить файл";onClicked:root.showTool("plus")}
        }
        Rectangle {
            id:paper
            x:rail.x+96;y:sheet.topY;width:parent.width-x-sheet.pad
            height:Math.max(50,sheet.foot-y-40-(root.files.length?44:0))
            color:"#fdfdfe";border.color:body.activeFocus?"#d5cfeb":"#eaeaf0";radius:14
            Flickable {
                id:scroll
                anchors.fill:parent;anchors.margins:14
                contentWidth:width;contentHeight:Math.max(height,body.height+10)
                clip:true;boundsBehavior:Flickable.StopAtBounds
                ScrollBar.vertical:ScrollBar {}
                function reveal() {
                    let r=body.cursorRectangle
                    if(r.y<contentY) contentY=r.y
                    else if(r.y+r.height>contentY+height) contentY=r.y+r.height-height
                }
                MouseArea {anchors.fill:parent;onClicked:{body.forceActiveFocus();body.cursorPosition=body.length}}
                Repeater {
                    model:root.ruled ? Math.ceil(scroll.height/body.pitch)+2 : 0
                    Rectangle {
                        x:0;width:scroll.width-8;height:1;color:"#e7e7ef"
                        y:Math.round((Math.floor(scroll.contentY/body.pitch)+index+1)*body.pitch)-1
                    }
                }
                TextEdit {
                    id:body
                    objectName:"noteBodyInput"
                    readonly property real pitch: Math.max(18,contentHeight/Math.max(1,lineCount))
                    width:scroll.width-10
                    textFormat:TextEdit.RichText
                    wrapMode:TextEdit.Wrap
                    selectByMouse:true;persistentSelection:true
                    font.family:root.family;font.pixelSize:18
                    color:"#262630";selectionColor:"#d6ceff";selectedTextColor:"#25252a"
                    Keys.onPressed: event => root.handleTyping(event)
                    onCursorPositionChanged: {
                        if (root.pendingFormat && length === root.pendingLength && cursorPosition !== root.pendingStart)
                            root.pendingFormat = false
                    }
                    onTextChanged: if (root.pendingFormat) root.finishInput()
                    onSelectedTextChanged: if (selectionStart !== selectionEnd) root.pendingFormat = false
                    onCursorRectangleChanged:Qt.callLater(scroll.reveal)
                    Text {visible:!body.length;text:"Начни писать…";font:body.font;color:"#92929d"}
                }
            }
        }
        ListView {
            x:paper.x;y:paper.y+paper.height+4;width:paper.width;height:40
            visible:root.files.length>0;orientation:ListView.Horizontal;spacing:6;clip:true
            model:root.files
            delegate:Btn {
                required property var modelData
                required property int index
                text: modelData.name + "  ×"
                chip: true
                symbol: "file"
                hint: "Убрать из записи"
                onClicked: root.removeFile(index)
            }
        }
        Text {
            x:paper.x;width:saveBtn.x-x-14;y:sheet.foot-height/2
            text:root.message||root.countLabel(root.words);color:root.message?"#a53e44":"#73737f"
            font.family:root.family;font.pixelSize:14;horizontalAlignment:Text.AlignRight;wrapMode:Text.Wrap
        }
        Btn {
            id:saveBtn;objectName:"saveButton"
            anchors.right:parent.right;anchors.rightMargin:sheet.pad;y:sheet.foot-24
            text:"Сохранить";width:145;height:48;dark:true;font.pixelSize:16
            onClicked:root.save()
        }
        Popup {
            id: confirmDelete
            objectName: "confirmDelete"
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: Math.min(396, parent.width - 32)
            padding: 22
            modal: true
            focus: true
            closePolicy: Popup.CloseOnEscape
            onOpened: cancelDelete.forceActiveFocus()
            background: Rectangle {
                radius: 18
                color: "#ffffff"
                border.color: "#e0e0e7"
            }
            contentItem: Column {
                spacing: 14
                Text {
                    text: "Удалить заметку?"
                    font.family: root.family
                    font.pixelSize: 20
                    font.bold: true
                    color: "#202024"
                }
                Text {
                    width: parent.width
                    text: titleField.text.trim() || "Без названия"
                    textFormat: Text.PlainText
                    font.family: root.family
                    font.pixelSize: 16
                    color: "#202024"
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: "Заметка и все её вложения будут удалены без возможности восстановления."
                    font.family: root.family
                    font.pixelSize: 15
                    color: "#595961"
                    wrapMode: Text.Wrap
                }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    Btn {
                        id: cancelDelete
                        objectName: "cancelDeleteButton"
                        text: "Отмена"
                        onClicked: confirmDelete.close()
                    }
                    Btn {
                        objectName: "confirmDeleteButton"
                        text: "Удалить"
                        dark: true
                        background: Rectangle {
                            radius: 12
                            color: parent.down ? "#922828" : parent.hovered ? "#ad3333" : "#c13939"
                        }
                        onClicked: root.deleteNote()
                    }
                }
            }
        }
        Popup {
            id:options
            objectName:"toolMenu"
            x:root.tool==="type"?sheet.pad:paper.x
            y:root.tool==="type"?meta.y+44:Math.max(8,sheet.foot-height-12)
            width:Math.min(356,sheet.width-x-8);height:fields.implicitHeight+32
            padding:16;focus:true
            background:Rectangle {color:"white";radius:18;border.color:"#d8d8e3"}
            contentItem:Column {
                id:fields;spacing:12
                Repeater {
                    model:root.tool==="type"?root.types:[]
                    Btn {
                        required property int index
                        required property string modelData
                        objectName:"kind"+index
                        width:fields.width;symbol:root.glyphs[index];text:modelData;active:index===root.kind
                        onClicked:{ root.kind=index;root.message="";options.close() }
                    }
                }
                Text {visible:root.tool!=="type";text:sheet.tips[root.tool]||"";font.family:root.heading;font.pixelSize:21;color:"#24242a"}
                Row {
                    visible:root.tool==="calendar";spacing:8
                    Field {id:dateField;objectName:"dateField";inputMask:"99.99.9999";width:136}
                    Btn {text:"Сегодня";chip:true;onClicked:dateField.text=Qt.formatDate(new Date(),"dd.MM.yyyy")}
                    Btn {text:"+1";hint:"Завтра";chip:true;onClicked:dateField.text=Qt.formatDate(new Date(Date.now()+86400000),"dd.MM.yyyy")}
                }
                CheckBox {id:allDay;visible:root.tool==="clock"&&root.kind===1;text:"Весь день"}
                Row {
                    visible:root.tool==="clock"&&!(root.kind===1&&allDay.checked);spacing:8
                    Field {id:begin;objectName:"begin";inputMask:"99:99";width:105}
                    Text {visible:root.kind===1;text:"до";anchors.verticalCenter:parent.verticalCenter}
                    Field {id:finish;visible:root.kind===1;inputMask:"99:99";width:105}
                }
                Field {id:place;visible:root.tool==="place";width:parent.width;placeholderText:"Где проходит событие?"}
                ComboBox {id:repeatBox;visible:root.tool==="repeat";width:parent.width;model:["Без повтора","Ежедневно","По будням","Еженедельно","Пн и Ср","Ежемесячно"]}
                ComboBox {id:alarm;visible:root.tool==="bell";width:parent.width;model:["Без напоминания","В момент начала","За 5 минут","За 15 минут","За 30 минут","За час","За день"]}
                Row {
                    visible:root.tool==="color";spacing:6
                    Repeater {
                        model:["#b5a6f0","#87bded","#8fceba","#eec17b","#ea999f","#b1b5c0"]
                        Btn {
                            required property string modelData
                            width:42;active:root.tint===modelData
                            Rectangle {anchors.centerIn:parent;width:24;height:24;radius:12;color:parent.modelData}
                            onClicked:{root.tint=modelData;options.close()}
                        }
                    }
                }
                Btn {visible:root.tool!=="type"&&root.tool!=="color";text:"Готово";dark:true;anchors.right:parent.right;onClicked:{root.message="";options.close()}}
            }
        }
    }
}
