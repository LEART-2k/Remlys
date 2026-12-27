"""Small self-contained WordprocessingML writer for Remlys, no Office install needed."""
from io import BytesIO
from xml.sax.saxutils import escape
from zipfile import ZipFile, ZIP_DEFLATED
import re

OFFICE = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
PACK = 'http://schemas.openxmlformats.org/package/2006/relationships'
WORD = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
DRAW = 'http://schemas.openxmlformats.org/drawingml/2006'
HEADER = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'

def clean(text):
    return escape(re.sub(r'[\x00-\x08\x0b\x0c\x0e-\x1f\ud800-\udfff\ufffe\uffff]', '', text))

def text_block(text, size, color, bold, gap):
    value = clean(text).replace('\t','</w:t><w:tab/><w:t xml:space="preserve">').replace('\n','</w:t><w:br/><w:t xml:space="preserve">')
    return (f'<w:p><w:pPr><w:spacing w:after="{gap*15}"/></w:pPr><w:r><w:rPr>'
            f'<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri"/>{"<w:b/>" if bold else ""}'
            f'<w:color w:val="{color[1:]}"/><w:sz w:val="{round(size*1.5)}"/></w:rPr>'
            f'<w:t xml:space="preserve">{value}</w:t></w:r></w:p>')

def image_block(idx,width,height):
    x,y = max(1,int(width*9525)), max(1,int(height*9525))
    return f"""<w:p><w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">
      <wp:extent cx="{x}" cy="{y}"/><wp:docPr id="{idx}" name="Remlys {idx}"/>
      <a:graphic><a:graphicData uri="{DRAW}/picture"><pic:pic>
      <pic:nvPicPr><pic:cNvPr id="{idx}" name="Image {idx}"/><pic:cNvPicPr/></pic:nvPicPr>
      <pic:blipFill><a:blip r:embed="rId{idx}"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>
      <pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="{x}" cy="{y}"/></a:xfrm>
      <a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>
      </pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>"""

def word_bytes(doc):
    output = BytesIO()
    body = [text_block("Remlys",15,doc.accent,True,18)]
    links = []
    with ZipFile(output,'w',ZIP_DEFLATED) as z:
        z.writestr('[Content_Types].xml',HEADER+"""<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml" ContentType="application/xml"/>
          <Default Extension="gif" ContentType="image/gif"/>
          <Default Extension="png" ContentType="image/png"/>
          <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>""")
        z.writestr('_rels/.rels',HEADER+f'<Relationships xmlns="{PACK}"><Relationship Id="rId1" Type="{OFFICE}/officeDocument" Target="word/document.xml"/></Relationships>')
        for kind, args in doc.blocks:
            if kind=='text':
                body.append(text_block(*args))
            else:
                data,ext,w,h=args
                idx=len(links)+1
                name=f'media/image{idx}.{ext}'
                z.writestr('word/'+name,data)
                links.append(f'<Relationship Id="rId{idx}" Type="{OFFICE}/image" Target="{name}"/>')
                body.append(image_block(idx,w,h))
        margin=doc.pad*15
        body.append(f'<w:sectPr><w:pgSz w:w="{doc.w*15}" w:h="{doc.h*15}"/><w:pgMar w:top="{margin}" w:right="{margin}" w:bottom="{margin}" w:left="{margin}" w:header="360" w:footer="360" w:gutter="0"/></w:sectPr>')
        z.writestr('word/_rels/document.xml.rels',HEADER+f'<Relationships xmlns="{PACK}">'+''.join(links)+'</Relationships>')
        z.writestr('word/document.xml',HEADER+f'<w:document xmlns:w="{WORD}" xmlns:r="{OFFICE}" xmlns:wp="{DRAW}/wordprocessingDrawing" xmlns:a="{DRAW}/main" xmlns:pic="{DRAW}/picture"><w:body>'+''.join(body)+'</w:body></w:document>')
    return output.getvalue()
