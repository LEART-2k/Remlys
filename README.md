<div align="center">
<a name="top"></a>
<img src="view/qml/assets/gifs/winter/wave.gif" width="104" alt="Кот Remlys в новогодней шапке / Remlys winter mascot">

# Remlys

**❄️ 1.0 Beta Frost**　·　**Windows x64**　·　**BBBW Studio**

Записывайте идеи, планируйте встречи и вовремя вспоминайте о важном.<br>
Capture ideas, plan your day and get a reminder when it matters.

[![Скачать Remlys для Windows x64](https://img.shields.io/badge/Download-Windows_x64-7655C9?style=for-the-badge&logo=github&logoColor=white)](https://github.com/LEART-2k/Remlys/releases/download/v1.0.0-beta/Remlys-Setup.1.0.beta-x64.exe) [![Все версии / Releases](https://img.shields.io/badge/Releases-343B54?style=for-the-badge&logo=github&logoColor=white)](https://github.com/LEART-2k/Remlys/releases) [![Сообщить об ошибке / Issues](https://img.shields.io/badge/Issues-A34768?style=for-the-badge&logo=github&logoColor=white)](https://github.com/LEART-2k/Remlys/issues)

![Python](https://img.shields.io/badge/Python-3776AB?style=flat-square&logo=python&logoColor=white) ![QML](https://img.shields.io/badge/QML-26765B?style=flat-square&logo=qt&logoColor=white) ![PySide6](https://img.shields.io/badge/PySide6-226955?style=flat-square&logo=qt&logoColor=white) ![attrs](https://img.shields.io/badge/attrs-466887?style=flat-square&logo=python&logoColor=white) ![SQLite](https://img.shields.io/badge/SQLite-20567C?style=flat-square&logo=sqlite&logoColor=white)

[Скачать для Windows x64](https://github.com/LEART-2k/Remlys/releases/download/v1.0.0-beta/Remlys-Setup.1.0.beta-x64.exe)　·　[Русский](#ru)　·　[English](#en)　·　[Галерея / Gallery](#gallery)　·　[Обратная связь / Feedback](#feedback)

</div>

[![Главный экран Remlys с видом на Альпийскую деревню / Remlys home with the Alpine Village theme](docs/screenshots/frost.png)](docs/screenshots/frost.png)

<a name="ru"></a>

## Русский

**Remlys** — органайзер для Windows, в котором рядом живут заметки, расписание и напоминания. На главном экране видны важные записи и ближайшие дела. В боковой панели под рукой избранное, закреплённые и недавние заметки, а кнопка «+» позволяет быстро добавить новую запись.

Программа работает **без интернета и регистрации**. Заметки, события и напоминания хранятся в одной базе данных на компьютере.

### 📝 От короткой записи до плана поездки

В заметке «Зимний выезд» можно собрать всё, что понадобится в дороге. В начале оставить время отправления, ниже записать маршрут и список вещей, а к самой заметке прикрепить билет и фотографию места встречи.

- **Редактор.** Выделяйте важные слова жирным или курсивом, составляйте списки и рисуйте от руки. Изображения и GIF можно разместить рядом с текстом.
- **Автосохранение.** Пока вы пишете, Remlys сохраняет черновик. Удобно, если приходится отвлечься посреди длинной записи.
- **Поиск и избранное.** Закрепите план предстоящей поездки вверху списка. Добавьте в избранное записи, к которым возвращаетесь регулярно, или найдите старую заметку по нескольким словам.
- **Корзина.** Случайно удалённую заметку можно вернуть. Вы сами выбираете, сколько хранить удалённые записи, от 1 до 30 дней.

<a name="notes"></a>

| Заметки · Notes | Редактор · Editor |
|:---:|:---:|
| [![Заметки · Notes](docs/screenshots/notes.png)](docs/screenshots/notes.png) | [![Редактор · Editor](docs/screenshots/editor.png)](docs/screenshots/editor.png) |

### 📅 Расписание и напоминания

**Расписание** отвечает на вопрос «Когда?». Добавьте время и место встречи, а для еженедельной тренировки включите повтор. В режиме дня удобно проверить ближайшие события, в режиме недели — найти свободный вечер. Месяц и год пригодятся для длинных планов.

**Напоминание** помогает решить, когда пора действовать. Поезд отправляется в 10 утра, но выйти из дома нужно гораздо раньше. Привяжите напоминание к поездке, а накануне поставьте отдельное — зарядить наушники. Если сейчас неудобно, напоминание можно отложить.

<a name="calendar"></a>

| Расписание · Schedule | Напоминания · Reminders |
|:---:|:---:|
| [![Расписание · Schedule](docs/screenshots/calendar.png)](docs/screenshots/calendar.png) | [![Напоминания · Reminders](docs/screenshots/reminders.png)](docs/screenshots/reminders.png) |

### 🔔 Где появится уведомление?

| Режим | Как он работает |
|:---|:---|
| **Автоматический** | Пока окно открыто или Remlys находится в трее, поверх других окон появляется карточка Remlys. При выходе через меню в трее приложение передаёт ближайшие напоминания Windows. |
| **Remlys** | Показывает только карточки приложения. Для этого Remlys должна оставаться запущенной. |
| **Windows** | Использует системные уведомления Windows. |
| **Оба** | При работающей Remlys можно получить и карточку приложения, и системное уведомление. |

Выберите размер, оформление и положение карточки на экране. На время занятий или отдыха можно включить тихие часы. Показ системных баннеров зависит от настроек уведомлений Windows.

### 📤 Как поделиться записями

Экспортируйте одну заметку, целый раздел или подборку по фильтрам. Например, друзьям можно отправить только записи о поездке, оставив личные заметки в органайзере.

| Формат | Когда пригодится |
|:---|:---|
| **PDF** | Распечатать маршрут или отправить готовый документ. |
| **Word · DOCX** | Передать план другому человеку для дальнейшей правки. |
| **HTML** | Открыть заметку в браузере и сохранить анимацию GIF. |
| **TXT** | Забрать только текст и названия вложений без оформления. |

<a name="notifications"></a>

| Уведомления · Notifications | Экспорт · Export |
|:---:|:---:|
| [![Уведомления · Notifications](docs/screenshots/notifications.png)](docs/screenshots/notifications.png) | [![Экспорт · Export](docs/screenshots/export.png)](docs/screenshots/export.png) |

### ❄️ Что особенного в Frost

Светлая и тёмная темы работают круглый год. Эффект **«Жидкое стекло»** добавляет полупрозрачные панели, сквозь которые виден фон. Зимой можно выбрать один из шести пейзажей, включить падающий снег, развесить гирлянды и посмотреть, сколько осталось до Нового года. Даже кот на главной странице примеряет праздничную шапку.

[Посмотреть все темы ↓](#gallery)　·　[К началу ↑](#top)

---

<a name="en"></a>

## English

**Remlys** is a Windows organizer that brings notes, schedules and reminders together. The home screen shows important entries and upcoming tasks. Favorites, pinned notes and recent entries are within reach in the sidebar. Use the + button to add something new.

Remlys works **offline, without an account**. Your notes, events and reminders live in a single database on your computer.

### 📝 From a quick thought to a travel plan

The *Winter getaway* note in the screenshots is a good place to start. Put your departure time at the top, sketch the route, make a packing list and attach your ticket and a photo of the meeting point.

- **Editor.** Use bold and italics, create lists and draw freehand. Place images and animated GIFs alongside your text.
- **Autosave.** Remlys saves your draft as you type, even if you have to step away halfway through a sentence.
- **Search and favorites.** Pin the itinerary to the top of your list for the weekend. Mark notes you return to often as favorites, or find an older entry by typing a few words.
- **Trash.** Restore a note you deleted by mistake. Choose how long deleted notes stay in the trash, from 1 to 30 days.

### 📅 Events and reminders

Add a time and place to an event, or set a weekly repeat for a regular class. Switch to **day** view for your next appointment, **week** view to find a free evening, or **month** and **year** views to plan further ahead.

Your train might leave at 10 a.m., but you need to leave home much earlier. Link a reminder to the departure and set a separate one for the night before to charge your headphones. If you’re busy when a reminder appears, you can snooze it.

### 🔔 How notifications work

| Mode | What to expect |
|:---|:---|
| **Automatic** | Remlys cards appear above other windows while the app is open or in the system tray. When you exit through the tray menu, Remlys hands upcoming reminders over to Windows. |
| **Remlys** | Only in-app cards appear. Keep Remlys running, even if it’s just in the tray. |
| **Windows** | Reminders use the Windows notification system. |
| **Both** | While Remlys is running, you can receive both a Remlys card and a Windows notification. |

Choose the size, style and screen position of your cards. Set quiet hours for study or sleep. Windows notification settings determine whether system banners appear.

### 📤 Sharing your notes

Export one note, a whole section or a filtered selection. For a group trip, you can share the itinerary and leave your personal entries out.

| Format | Best for |
|:---|:---|
| **PDF** | Printing a route or sending a finished document. |
| **Word · DOCX** | Handing a draft to someone else for editing. |
| **HTML** | Viewing a note in a browser with animated GIFs intact. |
| **TXT** | Keeping plain text and attachment names without formatting. |

### ❄️ The Frost edition

Choose light or dark mode year-round, then turn on **Liquid Glass** to let the background show through translucent panels. For winter, pick one of six landscapes, add falling snow and festive lights, and count down to the New Year. Even the cat on the home screen gets a holiday hat.

[Notes and editor ↑](#notes)　·　[Calendar and reminders ↑](#calendar)　·　[Notifications and export ↑](#notifications)

---

<a name="gallery"></a>

## Галерея / Gallery

Нажмите на изображение, чтобы рассмотреть детали.<br>
Select an image to open it at full size.

<a name="welcome"></a>

| Первый запуск · Welcome | Оформление · Personalization |
|:---:|:---:|
| [![Первый запуск · Welcome](docs/screenshots/welcome.png)](docs/screenshots/welcome.png) | [![Оформление · Personalization](docs/screenshots/seasons.png)](docs/screenshots/seasons.png) |

<a name="light"></a>

| Светлая тема · Light | Тёмное стекло · Dark Glass |
|:---:|:---:|
| [![Светлая тема · Light](docs/screenshots/light.png)](docs/screenshots/light.png) | [![Тёмное стекло · Dark Glass](docs/screenshots/glass.png)](docs/screenshots/glass.png) |

<a name="winter-notes"></a>

| Зимнее стекло · Winter Glass | Заметки · Notes |
|:---:|:---:|
| [![Зимнее стекло · Winter Glass](docs/screenshots/winter-notes.png)](docs/screenshots/winter-notes.png) | [![Заметки · Notes](docs/screenshots/notes.png)](docs/screenshots/notes.png) |

### Шесть зимних пейзажей / Six winter landscapes

<a name="arctic"></a>

| Арктика · Arctic | Полярная ночь · Polar Night |
|:---:|:---:|
| [![Арктика · Arctic](docs/screenshots/arctic.png)](docs/screenshots/arctic.png) | [![Полярная ночь · Polar Night](docs/screenshots/polar.png)](docs/screenshots/polar.png) |

<a name="christmas"></a>

| Рождество · Christmas | Праздничная ель · Christmas Tree |
|:---:|:---:|
| [![Рождество · Christmas](docs/screenshots/christmas.png)](docs/screenshots/christmas.png) | [![Праздничная ель · Christmas Tree](docs/screenshots/tree.png)](docs/screenshots/tree.png) |

<a name="frost"></a>

| Альпийская деревня · Alpine Village | Зимний маяк · Winter Lighthouse |
|:---:|:---:|
| [![Альпийская деревня · Alpine Village](docs/screenshots/frost.png)](docs/screenshots/frost.png) | [![Зимний маяк · Winter Lighthouse](docs/screenshots/lighthouse.png)](docs/screenshots/lighthouse.png) |

---

<a name="feedback"></a>

<div align="center">

### Обратная связь / Feedback

Нашли ошибку? Укажите версию Windows и опишите, как повторить проблему.<br>
Found a bug? Include your Windows version and the steps to reproduce it.

[Сообщить об ошибке / Report a bug](https://github.com/LEART-2k/Remlys/issues)　·　[Дневник разработки / Devlog](https://boosty.to/bbbwstudio)　·　[↑ Наверх / Back to top](#top)

**BBBW Studio**　·　LEART & Leart2z<br>
<sub>Bug Big Bad Wolf　·　© 2026 LEART-2k　·　All rights reserved.</sub>

</div>
