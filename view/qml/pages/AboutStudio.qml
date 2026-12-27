import QtQuick
import QtQuick.Controls.Basic
import "../components"
import "../styles"

Column {
    id:about
    spacing:12
    property int expanded:-1
    readonly property string site:"https://bbbw-studio.netlify.app/ru/"
    readonly property var questions:[
        ["Как экспортировать записи?", "Нажми стрелку вниз на карточке или в открытой записи. Для анимированных GIF выбери HTML. Также доступны PDF, Word и TXT. Стрелка вверху раздела сохраняет все записи или выбранную категорию."],
        ["Где хранятся мои записи?", "В локальной базе remlys.db вместе с настройками и вложениями. Для резервной копии полностью закрой Remlys через трей и скопируй файл базы."],
        ["Как вернуть удалённую запись?", "Открой «Удалённые» и нажми «Восстановить». Текущий срок хранения — "+Prefs.data.trashDays+" дн. Его можно изменить в разделе «Хранилище и данные»."],
        ["Как включить снег?", "В разделе «Персонализация» открой «Сезоны». Включи новогоднее оформление и падающий снег. Для движения нужны включённые анимации и скорость выше нуля."],
        ["Работают ли напоминания после выхода?", "Выбери автоматический, комбинированный или системный режим и выйди через трей. Remlys передаст Windows до 256 ближайших уведомлений. В режиме «Remlys» программа должна оставаться запущенной."],
        ["Как сообщить об ошибке?", "Нажми «Сообщить об ошибке» ниже. Опиши шаги до ошибки и укажи версию приложения. Если прикладываешь снимок экрана, скрой личные данные."]
    ]
    component Ink:Text {
        font.family:Prefs.body;font.pixelSize:Prefs.px(14)
        color:Prefs.ink;wrapMode:Text.Wrap
    }
    component Heading:Ink {
        font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(21);topPadding:5
    }
    component LinkButton:Button {
        id:link
        required property string targetUrl
        font.family:Prefs.body;font.pixelSize:Prefs.px(14)
        height:40;horizontalPadding:14;palette.buttonText:Prefs.ink
        background:Glass { festive:true;hot:link.hovered;pushed:link.down;ring:link.visualFocus;radius:15;border.color:Prefs.line}
        onClicked:Qt.openUrlExternally(targetUrl)
    }
    Glass { festive:true;
        width:parent.width;height:hero.height+36;radius:20;border.color:Prefs.line
        Column {
            id:hero;x:20;y:18;width:parent.width-40;spacing:9
            Ink {
                width:parent.width
                text:Prefs.releaseLabel
                font.family:Prefs.title
                font.bold:true
                font.pixelSize:Prefs.px(30)
            }
            Ink {width:parent.width;text:"Заметки, расписание и напоминания в одном окне. Проект BBBW Studio для Windows.";color:Prefs.muted}
            Flow {
                width:parent.width;spacing:10;topPadding:6
                Button {
                    id:replay
                    objectName:"replayTour"
                    text:"Повторить обучение"
                    height:40;horizontalPadding:14
                    font.family:Prefs.body;font.pixelSize:Prefs.px(14)
                    palette.buttonText:Prefs.ink
                    background:Glass { festive:true;tint:Prefs.soft;radius:15;hot:replay.hovered;pushed:replay.down;ring:replay.visualFocus;border.color:Prefs.line}
                    onClicked:Prefs.replayTour()
                }
                LinkButton {text:"BBBW Studio  ↗";targetUrl:about.site;objectName:"studioLink"}
                LinkButton {text:"GitHub  ↗";targetUrl:"https://github.com/LEART-2k/Remlys"}
            }
        }
    }
    Heading {text:"Авторы"}
    Flow {
        width:parent.width;spacing:12
        Repeater {
            model:[["LEART","LEART-2k","#83aefb"],["leart2z","leart2z","#4fcbad"]]
            Button {
                id:person
                readonly property color tone:modelData[2]
                required property var modelData
                objectName:"author_"+modelData[1]
                width:about.width<540?about.width:(about.width-12)/2;height:76
                Accessible.name:modelData[0]+" · GitHub"
                background:Glass { festive:true;radius:17;border.color:Prefs.line;hot:person.hovered;pushed:person.down;ring:person.visualFocus}
                onClicked:Qt.openUrlExternally("https://github.com/"+modelData[1])
                Rectangle {
                    x:15;width:40;height:40;radius:20;anchors.verticalCenter:parent.verticalCenter
                    color:Qt.tint(Prefs.card,Qt.rgba(person.tone.r,person.tone.g,person.tone.b,.32))
                    Ink {anchors.centerIn:parent;text:person.modelData[0].slice(0,2);font.bold:true;font.pixelSize:Prefs.px(16)}
                }
                Column {
                    x:68;anchors.verticalCenter:parent.verticalCenter;spacing:3
                    Ink {text:person.modelData[0];font.bold:true;font.pixelSize:Prefs.px(16)}
                    Ink {text:"@"+person.modelData[1];color:Prefs.muted;font.pixelSize:Prefs.px(13)}
                }
                Ink {anchors.right:parent.right;anchors.rightMargin:18;anchors.verticalCenter:parent.verticalCenter;text:"↗";color:Prefs.muted}
            }
        }
    }
    Heading {text:"Частые вопросы · FAQ"}
    Glass { festive:true;
        width:parent.width;height:questionsList.height+12;border.color:Prefs.line
        Column {
            id:questionsList;y:6;width:parent.width
            Repeater {
                model:about.questions
                Item {
                    id:item
                    required property int index
                    required property var modelData
                    readonly property bool opened:about.expanded===index
                    width:questionsList.width
                    height:question.height+(opened?answer.implicitHeight+16:0)
                    clip:true
                    Behavior on height {NumberAnimation{duration:Prefs.ms(180);easing.type:Easing.OutCubic}}
                    Rectangle {visible:item.index>0;anchors.horizontalCenter:parent.horizontalCenter;width:parent.width-32;height:1;color:Prefs.line}
                    Button {
                        id:question
                        objectName:"faq"+item.index
                        width:parent.width-12;x:6;height:Math.max(50,caption.implicitHeight+24)
                        Accessible.name:item.modelData[0]
                        background:Rectangle {radius:12;color:question.visualFocus?Prefs.soft:"transparent";HoverPlate {control:question}}
                        Ink {id:caption;x:12;width:parent.width-48;anchors.verticalCenter:parent.verticalCenter;text:item.modelData[0];font.weight:Font.Medium}
                        Ink {
                            text:"+";font.pixelSize:22;anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter
                            rotation:item.opened?45:0
                            Behavior on rotation {NumberAnimation{duration:Prefs.ms(165)}}
                        }
                        onClicked:about.expanded=item.opened?-1:item.index
                    }
                    Ink {id:answer;x:18;width:parent.width-36;y:question.height;text:item.modelData[1];color:Prefs.muted;lineHeight:1.2}
                }
            }
        }
    }
    Flow {
        width:parent.width;spacing:10
        LinkButton {text:"Сообщить об ошибке  ↗";targetUrl:about.site+"bug"}
        LinkButton {text:"Предложить идею  ↗";targetUrl:about.site+"idea"}
    }
}
