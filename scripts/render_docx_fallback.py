from __future__ import annotations

import base64
import sys
from pathlib import Path

import mammoth
from xhtml2pdf import pisa


def image_converter(image):
    with image.open() as handle:
        payload = base64.b64encode(handle.read()).decode("ascii")
    return {"src": f"data:{image.content_type};base64,{payload}"}


def main() -> None:
    source = Path(sys.argv[1]).resolve()
    target = Path(sys.argv[2]).resolve()
    target.parent.mkdir(parents=True, exist_ok=True)
    with source.open("rb") as handle:
        result = mammoth.convert_to_html(handle, convert_image=mammoth.images.img_element(image_converter))
    css = """
    @page { size: A4; margin: 16mm 15mm 17mm 15mm; }
    body { font-family: Arial, sans-serif; color: #173029; font-size: 9.2pt; line-height: 1.32; }
    h1 { color: #163f3a; font-size: 19pt; margin: 8pt 0 5pt; page-break-before: always; }
    h1:first-of-type { page-break-before: avoid; }
    h2 { color: #246a5d; font-size: 13pt; margin: 8pt 0 4pt; page-break-after: avoid; }
    h3 { color: #9b6a22; font-size: 11pt; page-break-after: avoid; }
    p { margin: 0 0 5pt; }
    table { width: 100%; border-collapse: collapse; margin: 5pt 0 8pt; page-break-inside: avoid; }
    th { background: #163f3a; color: white; font-weight: bold; }
    td, th { border: 0.5pt solid #b9c9c1; padding: 4pt; vertical-align: top; }
    tr:nth-child(even) td { background: #eef5f0; }
    img { max-width: 100%; height: auto; margin: 6pt 0; }
    ul, ol { margin: 2pt 0 6pt 15pt; padding: 0; }
    """
    html = f"<!doctype html><html><head><meta charset='utf-8'><style>{css}</style></head><body>{result.value}</body></html>"
    with target.open("wb") as output:
        status = pisa.CreatePDF(html, dest=output, encoding="utf-8")
    if status.err:
        raise SystemExit(f"xhtml2pdf reported {status.err} errors")
    print(target)
    for message in result.messages:
        print(f"MAMMOTH_{message.type.upper()}: {message.message}")


if __name__ == "__main__":
    main()
