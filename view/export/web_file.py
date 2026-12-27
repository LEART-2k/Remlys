"""One portable, offline document with embedded photos and animated GIFs."""
from base64 import b64encode
from html import escape


def web_bytes(document):
    title = escape(document.title)
    parts = ['''<!doctype html><html lang="ru"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; style-src 'unsafe-inline'">
<title>''' + title + ''' · Remlys</title>
<style>
body{margin:auto;max-width:760px;padding:4vw;background:#f1f5fb;color:#20283a;font:17px/1.6 "Segoe UI",sans-serif;overflow-wrap:anywhere}
header{color:#315fb3;font-weight:700;letter-spacing:.04em}
h1,h2{line-height:1.2;margin:.55em 0}
h1{font-size:clamp(26px,5vw,39px)}
h2{font-size:23px}
article{background:white;border:1px solid #dfe6f2;border-radius:20px;padding:clamp(16px,4vw,36px);margin:18px 0}
p{white-space:pre-wrap;margin:0 0 .45em}
.meta{color:#315fb3;font-size:15px;margin-bottom:16px}
img{display:block;max-width:100%;height:auto;margin:18px auto;border-radius:12px}
@media print{body{background:white}article{border:0;padding:0}img{max-height:85vh;object-fit:contain}}
</style><body><header>Remlys</header><h1>''' + title + '</h1>']
    opened = False
    for kind, args in document.blocks[1:]:
        if kind == 'text' and args[1] == 8:
            continue
        if not opened or (kind == 'text' and args[1] == 23):
            if opened:
                parts.append('</article>')
            parts.append('<article>')
            opened = True
        if kind == 'image':
            data, ext, *_ = args
            encoded = b64encode(data).decode('ascii')
            parts.append(f'<img alt="Вложение" src="data:image/{ext};base64,{encoded}">')
        else:
            text, size, color, *_ = args
            tag = 'h2' if size == 23 else 'h3' if size == 19 else 'p'
            attr = ' class="meta"' if size == 15 and color == document.accent else ''
            parts.append(f'<{tag}{attr}>{escape(text)}</{tag}>')
    if opened:
        parts.append('</article>')
    parts.append('</body></html>')
    return '\n'.join(parts).encode('utf-8')
