"""Offline Remlys document layout shared by the preview and the PDF writer."""
from base64 import b64decode
from html.parser import HTMLParser
from pathlib import Path
from .word_file import word_bytes
from .web_file import web_bytes
from PySide6.QtCore import (QObject, Slot, Qt, QUrl, QSaveFile, QIODevice, QBuffer,
                            QRectF, QSizeF, QMarginsF, QPointF)
from PySide6.QtGui import (QColor, QFont, QImage, QImageReader, QPainter, QPen,
    QPageSize, QPdfWriter, QTextBlockFormat, QTextCharFormat, QTextCursor,
    QAbstractTextDocumentLayout, QTextDocument, QTextImageFormat, QTextOption)


class Pictures(HTMLParser):
    def __init__(self):
        super().__init__()
        self.urls = []

    def handle_starttag(self, tag, attrs):
        if tag == 'img':
            attrs = dict(attrs)
            alt = attrs.get('alt') or ''
            self.urls.append(alt if alt.startswith(('file:', 'data:image/')) else attrs.get('src', ''))


class Document:
    def __init__(self, note, options):
        self.format = options.get('format','pdf')
        if self.format not in ('pdf','docx','txt','html'):
            raise ValueError('Неизвестный формат')
        self.blocks = []
        self.title = note.get('title') or 'Без названия'
        self.accent = '#315fb3' if not options.get('mono') else '#252934'
        self.paper = QPageSize(QPageSize.A5 if options.get('small') else QPageSize.A4)
        self.w, self.h = self.paper.sizePixels(96).toTuple()
        self.pad = 50 if options.get('small') else 68
        self.top = self.pad + 34
        width = self.w - 2*self.pad
        height = self.h - self.top - self.pad - 28
        self.doc = QTextDocument()
        self.doc.setDocumentMargin(0)
        self.doc.setPageSize(QSizeF(width, height))
        opt = self.doc.defaultTextOption()
        opt.setWrapMode(QTextOption.WrapAtWordBoundaryOrAnywhere)
        self.doc.setDefaultTextOption(opt)
        cursor = QTextCursor(self.doc)
        self.missing = 0

        def paragraph(text, size=17, color='#222938', bold=False, gap=7):
            self.blocks.append(('text',(str(text),size,color,bold,gap)))
            block = QTextBlockFormat()
            block.setBottomMargin(gap)
            if cursor.position():
                cursor.insertBlock(block)
            else:
                cursor.setBlockFormat(block)
            fmt = QTextCharFormat()
            font = QFont('Jost' if bold else 'Inter')
            font.setPixelSize(size)
            font.setBold(bold)
            fmt.setFont(font)
            fmt.setForeground(QColor(color))
            cursor.insertText(str(text), fmt)

        def picture(image, gif=None):
            key = QUrl('remlys:picture'+str(cursor.position()))
            self.doc.addResource(QTextDocument.ImageResource, key, image)
            factor = min(1., (width-4)/image.width(), (height-40)/image.height())
            fmt = QTextImageFormat()
            fmt.setName(key.toString())
            fmt.setWidth(image.width()*factor)
            fmt.setHeight(image.height()*factor)
            cursor.insertBlock(QTextBlockFormat())
            cursor.insertImage(fmt)
            if self.format in ('docx','html'):
                if gif:
                    payload,ext = gif,'gif'
                else:
                    buf = QBuffer()
                    buf.open(QIODevice.WriteOnly)
                    if not image.save(buf,'PNG'):
                        raise ValueError('Не удалось подготовить изображение')
                    payload,ext = bytes(buf.data()),'png'
                self.blocks.append(('image',(payload,ext,fmt.width(),fmt.height())))

        def entry(note, grouped):
            if grouped:
                paragraph(note.get('title') or 'Без названия',23,self.accent,True,9)
            if note.get('kind'):
                clock = 'Весь день' if note.get('allDay') else ' – '.join(filter(None,[note.get('begin'),note.get('finish')]))
                parts = [note.get('date'),clock,note.get('location')]
                if not any(parts[:2]):
                    parts.insert(0,note.get('stamp'))
                if note['kind']==2:
                    parts.append('Выполнено' if note.get('done') else 'Не выполнено')
                for key,labels in [('repeatIndex',['','Ежедневно','По будням','Еженедельно','Пн и Ср','Ежемесячно']),
                                   ('alarmIndex',['','В момент начала','За 5 минут','За 15 минут','За 30 минут','За час','За день'])]:
                    idx=int(note.get(key) or 0)
                    if 0<idx<len(labels):
                        parts.append(labels[idx])
                meta='  ·  '.join(filter(None,parts))
                if meta:
                    paragraph(meta,15,self.accent)
            for line in (note.get('plain') or '').splitlines():
                paragraph(line or ' ')
            if options.get('media', True):
                photos = Pictures()
                photos.feed(note.get('html') or '')
                photos.urls.extend(p.get('url','') for p in note.get('loosePhotos',[]))
                other = []
                for attachment in note.get('files') or []:
                    url = attachment.get('url','') if isinstance(attachment,dict) else attachment
                    if Path(QUrl(url).fileName()).suffix.lower() in ('.gif','.jpg','.jpeg','.png','.webp','.bmp','.avif','.heic','.tiff','.tif'):
                        if url not in photos.urls:
                            photos.urls.append(url)
                    else:
                        other.append(url)
                if self.format=='txt':
                    names = ['Изображение' if url.startswith('data:') else QUrl(url).fileName() or 'Изображение' for url in photos.urls+other]
                    if (note.get('drawing') or {}).get('strokes'):
                        names.append('Рисунок')
                    if names:
                        paragraph('Вложения',19,self.accent,True)
                        for name in names:
                            paragraph(name,15)
                    return
                for url in photos.urls:
                    q = QUrl(url)
                    img = QImage()
                    gif = None
                    if url.startswith("data:image/"):
                        header, _, payload = url.partition(",")
                        if header.endswith(";base64"):
                            try:
                                raw = b64decode(payload, validate=True)
                            except ValueError:
                                raw = b""
                            img = QImage.fromData(raw)
                            if self.format in ("docx","html") and raw.startswith(b"GIF"):
                                gif = raw
                    elif q.isLocalFile() and not q.host() and not q.toLocalFile().startswith('//'):
                        reader = QImageReader(q.toLocalFile())
                        reader.setAutoTransform(True)
                        size = reader.size()
                        if size.isValid() and max(size.width(),size.height()) > 1800:
                            reader.setScaledSize(size.scaled(1800,1800,Qt.KeepAspectRatio))
                        is_gif = bytes(reader.format()).lower()==b'gif'
                        img = reader.read()
                        if self.format in ('docx','html') and is_gif and not img.isNull():
                            gif = Path(q.toLocalFile()).read_bytes()
                    if img.isNull():
                        self.missing += 1
                        paragraph('Изображение недоступно · '+('Фото' if url.startswith('data:') else q.fileName()[:90]),14,'#923c39')
                    else:
                        picture(img,gif)
                strokes = (note.get('drawing') or {}).get('strokes',[])
                if strokes:
                    img = QImage(1200,660,QImage.Format_RGB32)
                    img.fill(QColor('#faf9fe'))
                    painter = QPainter(img)
                    try:
                        painter.setRenderHint(QPainter.Antialiasing)
                        for stroke in strokes:
                            pen = QPen(QColor(stroke['color']),8,Qt.SolidLine,Qt.RoundCap,Qt.RoundJoin)
                            painter.setPen(pen)
                            points = stroke['points']
                            line = [QPointF(x*1200,y*660) for x,y in zip(points[::2],points[1::2])]
                            if len(line)==1:
                                painter.drawPoint(line[0])
                            elif line:
                                painter.drawPolyline(line)
                    finally:
                        painter.end()
                    picture(img)
                if other:
                    paragraph('Вложения',19,self.accent,True)
                    for url in other:
                        paragraph(QUrl(url).fileName(),15)
        paragraph(self.title,33,bold=True,gap=12)
        items=note.get('entries')
        if 'section' in note and not items:
            raise ValueError('Нет записей для экспорта')
        if items is None:
            entry(note,False)
        else:
            for i,item in enumerate(items):
                if i:
                    paragraph(' ',8)
                entry(item,True)
        self.count = self.doc.pageCount()

    def text(self):
        return '\r\n'.join(args[0] for kind,args in self.blocks if kind=='text')+'\r\n'

    def paint(self,p,i):
        p.save()
        try:
            p.fillRect(QRectF(0,0,self.w,self.h),Qt.white)
            font = QFont('Inter')
            font.setPixelSize(15)
            font.setBold(True)
            p.setFont(font)
            p.setPen(QColor(self.accent))
            p.drawText(self.pad,self.pad,'Remlys')
            p.fillRect(QRectF(self.pad,self.pad+12,self.w-2*self.pad,2),QColor(self.accent))
            font.setBold(False)
            font.setPixelSize(13)
            p.setFont(font)
            p.setPen(QColor('#515b6b'))
            p.drawText(QRectF(self.pad,self.h-self.pad-4,self.w-2*self.pad,24),
                       Qt.AlignRight | Qt.AlignVCenter, f'{i+1}  /  {self.count}')
            size = self.doc.pageSize()
            y = i*size.height()
            p.translate(self.pad,self.top-y)
            rect = QRectF(0,y,size.width(),size.height())
            p.setClipRect(rect)
            ctx = QAbstractTextDocumentLayout.PaintContext()
            ctx.clip = rect.adjusted(0, .5, 0, -.5)
            self.doc.documentLayout().draw(p,ctx)
        finally:
            p.restore()

    def write(self,path):
        output = QSaveFile(str(path))
        if not output.open(QIODevice.WriteOnly):
            raise OSError(output.errorString())
        if self.format!='pdf':
            data = {'docx':word_bytes, 'html':web_bytes, 'txt':lambda doc: doc.text().encode('utf-8-sig')}[self.format](self)
            if output.write(data)!=len(data) or not output.commit():
                raise OSError(output.errorString())
            return
        writer = QPdfWriter(output)
        writer.setPageSize(self.paper)
        writer.setResolution(96)
        writer.setPageMargins(QMarginsF(0,0,0,0))
        writer.setTitle(self.title)
        writer.setCreator('Remlys')
        p = QPainter(writer)
        if not p.isActive():
            raise OSError('Не удалось создать PDF')
        try:
            for i in range(self.count):
                if i and not writer.newPage():
                    raise OSError('Не удалось добавить страницу')
                self.paint(p,i)
        finally:
            p.end()
        del writer
        if not output.commit():
            raise OSError(output.errorString())


class PdfExport(QObject):
    document = None

    @Slot('QVariantMap','QVariantMap',result='QVariantMap')
    def prepare(self,note,options):
        self.document = None
        try:
            self.document = Document(note,options)
            return dict(count=self.document.count, missing=self.document.missing, plain=self.document.text() if self.document.format=='txt' else '')
        except Exception as e:
            return dict(error=str(e))

    @Slot(int,result=str)
    def preview(self,i):
        d = self.document
        if d is None or not 0 <= i < d.count:
            return ''
        img = QImage(d.w,d.h,QImage.Format_RGB32)
        p = QPainter(img)
        d.paint(p,i)
        p.end()
        buf = QBuffer()
        buf.open(QIODevice.WriteOnly)
        img.save(buf,'PNG')
        return 'data:image/png;base64,'+bytes(buf.data().toBase64()).decode()

    @Slot(QUrl,result=str)
    def save(self,url):
        try:
            ext='.'+self.document.format
            if not url.isLocalFile() or Path(url.toLocalFile()).suffix.lower()!=ext:
                return 'Выбери локальный файл с расширением '+ext
            self.document.write(url.toLocalFile())
            return ''
        except Exception as e:
            return 'Не удалось сохранить файл. '+str(e)

    @Slot()
    def clear(self):
        self.document = None
