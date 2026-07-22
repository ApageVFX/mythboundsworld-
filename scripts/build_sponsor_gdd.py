from __future__ import annotations

from datetime import date
from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "MYTHBOUNDS_GDD_SPONSOR.docx"
SHOTS = ROOT / "docs" / "screenshots"

BLUE = "2E74B5"
DARK_BLUE = "1F4D78"
INK = "17242C"
MUTED = "5D6B73"
GOLD = "D7B24A"
TEAL = "2B7C7C"
PALE = "F4F6F9"
PALE_BLUE = "EAF2F8"
PALE_GOLD = "FAF5E6"
PALE_GREEN = "EDF6EF"
WHITE = "FFFFFF"
RED = "A33E35"
GREEN = "3B7D55"


def set_cell_fill(cell, color: str) -> None:
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), color)


def set_cell_margins(cell, top=80, start=120, bottom=80, end=120) -> None:
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for margin, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{margin}"))
        if node is None:
            node = OxmlElement(f"w:{margin}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_repeat_table_header(row) -> None:
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = tr_pr.find(qn("w:tblHeader"))
    if tbl_header is None:
        tbl_header = OxmlElement("w:tblHeader")
        tr_pr.append(tbl_header)
    tbl_header.set(qn("w:val"), "true")


def keep_with_next(paragraph) -> None:
    p_pr = paragraph._p.get_or_add_pPr()
    keep = OxmlElement("w:keepNext")
    p_pr.append(keep)


def keep_lines(paragraph) -> None:
    p_pr = paragraph._p.get_or_add_pPr()
    keep = OxmlElement("w:keepLines")
    p_pr.append(keep)


def set_repeat_title_rows(table, count=1) -> None:
    for row in table.rows[:count]:
        set_repeat_table_header(row)


def normalize_table_geometry(tbl, total_dxa: int = 9360, indent_dxa: int = 120) -> None:
    """Write explicit DXA geometry so Word/Google Docs do not guess table widths."""
    cols = len(tbl.rows[0].cells) if tbl.rows else 1
    raw = []
    for cell in tbl.rows[0].cells:
        tc_w = cell._tc.get_or_add_tcPr().find(qn("w:tcW"))
        try:
            raw.append(int(tc_w.get(qn("w:w"))))
        except (AttributeError, TypeError, ValueError):
            raw.append(1)
    raw_total = sum(raw) or cols
    widths = [max(1, round(total_dxa * value / raw_total)) for value in raw]
    widths[-1] += total_dxa - sum(widths)

    tbl_pr = tbl._tbl.tblPr
    tbl_w = tbl_pr.find(qn("w:tblW"))
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(total_dxa))
    tbl_w.set(qn("w:type"), "dxa")
    tbl_ind = tbl_pr.find(qn("w:tblInd"))
    if tbl_ind is None:
        tbl_ind = OxmlElement("w:tblInd")
        tbl_pr.append(tbl_ind)
    tbl_ind.set(qn("w:w"), str(indent_dxa))
    tbl_ind.set(qn("w:type"), "dxa")

    grid = tbl._tbl.tblGrid
    for child in list(grid):
        grid.remove(child)
    for width in widths:
        grid_col = OxmlElement("w:gridCol")
        grid_col.set(qn("w:w"), str(width))
        grid.append(grid_col)

    for row in tbl.rows:
        for idx, cell in enumerate(row.cells):
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_mar = tc_pr.first_child_found_in("w:tcMar")
            if tc_mar is None:
                tc_mar = OxmlElement("w:tcMar")
                tc_pr.append(tc_mar)
            for side in ("start", "end"):
                margin = tc_mar.find(qn(f"w:{side}"))
                if margin is None:
                    margin = OxmlElement(f"w:{side}")
                    tc_mar.append(margin)
                margin.set(qn("w:w"), str(indent_dxa))
                margin.set(qn("w:type"), "dxa")
            tc_w = tc_pr.find(qn("w:tcW"))
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(widths[min(idx, len(widths) - 1)]))
            tc_w.set(qn("w:type"), "dxa")


def add_field(paragraph, instruction: str) -> None:
    run = paragraph.add_run()
    fld_char = OxmlElement("w:fldChar")
    fld_char.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = instruction
    separate = OxmlElement("w:fldChar")
    separate.set(qn("w:fldCharType"), "separate")
    fallback = OxmlElement("w:t")
    fallback.text = "Zaktualizuj pole w programie Word (Ctrl+A, F9)."
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.extend([fld_char, instr, separate, fallback, end])


def set_page_number(paragraph) -> None:
    paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    run = paragraph.add_run("MYTHBOUNDS  •  GDD 1.1   |   ")
    run.font.size = Pt(8)
    run.font.color.rgb = RGBColor.from_string(MUTED)
    add_field(paragraph, "PAGE")


def set_run(run, size=None, bold=None, color=None, name="Calibri", italic=None) -> None:
    run.font.name = name
    run._element.rPr.rFonts.set(qn("w:eastAsia"), name)
    if size is not None:
        run.font.size = Pt(size)
    if bold is not None:
        run.bold = bold
    if color:
        run.font.color.rgb = RGBColor.from_string(color)
    if italic is not None:
        run.italic = italic


def configure_document(doc: Document) -> None:
    section = doc.sections[0]
    section.page_width = Inches(8.5)
    section.page_height = Inches(11)
    section.top_margin = Inches(0.82)
    section.bottom_margin = Inches(0.78)
    section.left_margin = Inches(1.0)
    section.right_margin = Inches(1.0)
    section.header_distance = Inches(0.38)
    section.footer_distance = Inches(0.38)

    normal = doc.styles["Normal"]
    normal.font.name = "Calibri"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "Calibri")
    normal.font.size = Pt(10.5)
    normal.font.color.rgb = RGBColor.from_string(INK)
    normal.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    normal.paragraph_format.space_after = Pt(7)
    normal.paragraph_format.line_spacing = 1.26

    for style_name, size, color, before, after in (
        ("Title", 34, INK, 0, 10),
        ("Heading 1", 18, BLUE, 18, 9),
        ("Heading 2", 14, BLUE, 12, 6),
        ("Heading 3", 11.5, DARK_BLUE, 8, 4),
    ):
        style = doc.styles[style_name]
        style.font.name = "Calibri"
        style._element.rPr.rFonts.set(qn("w:eastAsia"), "Calibri")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor.from_string(color)
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.keep_with_next = True

    if "Lead" not in [s.name for s in doc.styles]:
        lead = doc.styles.add_style("Lead", WD_STYLE_TYPE.PARAGRAPH)
        lead.base_style = doc.styles["Normal"]
        lead.font.name = "Calibri"
        lead.font.size = Pt(13)
        lead.font.color.rgb = RGBColor.from_string(DARK_BLUE)
        lead.paragraph_format.space_after = Pt(12)
        lead.paragraph_format.line_spacing = 1.25
        lead.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.LEFT

    if "Caption Custom" not in [s.name for s in doc.styles]:
        cap = doc.styles.add_style("Caption Custom", WD_STYLE_TYPE.PARAGRAPH)
        cap.base_style = doc.styles["Normal"]
        cap.font.name = "Calibri"
        cap.font.size = Pt(8.5)
        cap.font.italic = True
        cap.font.color.rgb = RGBColor.from_string(MUTED)
        cap.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.CENTER
        cap.paragraph_format.space_after = Pt(8)
        cap.paragraph_format.keep_with_next = False

    if "Compact" not in [s.name for s in doc.styles]:
        compact = doc.styles.add_style("Compact", WD_STYLE_TYPE.PARAGRAPH)
        compact.base_style = doc.styles["Normal"]
        compact.font.name = "Calibri"
        compact.font.size = Pt(9.5)
        compact.paragraph_format.space_after = Pt(3)
        compact.paragraph_format.line_spacing = 1.15

    for section in doc.sections:
        header = section.header
        p = header.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        r = p.add_run("MYTHBOUNDS   /   GAME DESIGN DOCUMENT")
        set_run(r, 8, True, MUTED)
        footer = section.footer
        set_page_number(footer.paragraphs[0])


def p(doc, text="", style=None, bold_prefix=None):
    para = doc.add_paragraph(style=style)
    if bold_prefix and text.startswith(bold_prefix):
        r1 = para.add_run(bold_prefix)
        r1.bold = True
        para.add_run(text[len(bold_prefix):])
    else:
        para.add_run(text)
    keep_lines(para)
    return para


def bullets(doc, items, level=0):
    for item in items:
        para = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
        para.paragraph_format.left_indent = Inches(0.181 + 0.22 * level)
        para.paragraph_format.first_line_indent = Inches(-0.194)
        para.paragraph_format.space_after = Pt(4)
        para.paragraph_format.line_spacing = 1.16
        para.add_run(item)
        keep_lines(para)


def numbered(doc, items):
    for item in items:
        para = doc.add_paragraph(style="List Number")
        para.paragraph_format.left_indent = Inches(0.24)
        para.paragraph_format.first_line_indent = Inches(-0.19)
        para.paragraph_format.space_after = Pt(4)
        para.add_run(item)
        keep_lines(para)


def callout(doc, title: str, body: str, color=PALE_BLUE, accent=BLUE):
    table = doc.add_table(rows=1, cols=1)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    table.columns[0].width = Inches(6.35)
    cell = table.cell(0, 0)
    set_cell_fill(cell, color)
    set_cell_margins(cell, 140, 180, 130, 180)
    title_p = cell.paragraphs[0]
    title_p.paragraph_format.space_after = Pt(4)
    rr = title_p.add_run(title.upper())
    set_run(rr, 9, True, accent)
    body_p = cell.add_paragraph(body)
    body_p.paragraph_format.space_after = Pt(0)
    body_p.paragraph_format.line_spacing = 1.16
    keep_lines(body_p)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)


def table(doc, headers, rows, widths=None, font_size=8.8):
    tbl = doc.add_table(rows=1, cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.style = "Table Grid"
    tbl.autofit = False
    for i, text in enumerate(headers):
        cell = tbl.rows[0].cells[i]
        set_cell_fill(cell, PALE)
        set_cell_margins(cell)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        run = cell.paragraphs[0].add_run(str(text))
        set_run(run, font_size, True, DARK_BLUE)
    set_repeat_title_rows(tbl)
    for row_i, row in enumerate(rows):
        cells = tbl.add_row().cells
        for i, text in enumerate(row):
            set_cell_margins(cells[i])
            cells[i].vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if row_i % 2 == 1:
                set_cell_fill(cells[i], "FAFBFC")
            para = cells[i].paragraphs[0]
            para.style = doc.styles["Compact"]
            para.paragraph_format.space_after = Pt(0)
            run = para.add_run(str(text))
            set_run(run, font_size, False, INK)
    if widths:
        for row in tbl.rows:
            for i, width in enumerate(widths):
                row.cells[i].width = Inches(width)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)
    return tbl


def section_title(doc, number: str, title: str, subtitle: str | None = None):
    if len(doc.paragraphs) > 4:
        doc.add_page_break()
    para = doc.add_paragraph()
    para.paragraph_format.space_after = Pt(2)
    rr = para.add_run(number)
    set_run(rr, 10, True, GOLD)
    h = doc.add_heading(title, level=1)
    h.paragraph_format.space_before = Pt(0)
    if subtitle:
        lead = doc.add_paragraph(subtitle, style="Lead")
        keep_with_next(lead)


def add_image(doc, path: Path, caption: str, width=6.3):
    if not path.exists():
        return
    para = doc.add_paragraph()
    para.alignment = WD_ALIGN_PARAGRAPH.CENTER
    para.paragraph_format.space_before = Pt(4)
    para.paragraph_format.space_after = Pt(2)
    picture = para.add_run().add_picture(str(path), width=Inches(width))
    picture._inline.docPr.set("descr", caption)
    picture._inline.docPr.set("title", "Zrzut prototypu Mythbounds / CubeForge")
    cap = doc.add_paragraph(caption, style="Caption Custom")
    keep_lines(cap)


def add_cover(doc):
    for p0 in doc.sections[0].header.paragraphs:
        p0.text = ""
    for p0 in doc.sections[0].footer.paragraphs:
        p0.text = ""

    top = doc.add_table(rows=1, cols=1)
    top.alignment = WD_TABLE_ALIGNMENT.CENTER
    top.autofit = False
    cell = top.cell(0, 0)
    set_cell_fill(cell, INK)
    set_cell_margins(cell, 180, 220, 180, 220)
    cp = cell.paragraphs[0]
    cp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = cp.add_run("MYTHBOUNDS")
    set_run(r, 30, True, WHITE)
    sp = cell.add_paragraph()
    sp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    sr = sp.add_run("VOXELOWE ACTION RPG O PODRÓŻY, ODKRYWANIU I ROZWOJU")
    set_run(sr, 10, True, GOLD)
    sp.paragraph_format.space_after = Pt(0)

    add_image(doc, SHOTS / "0.35" / "mythbounds_first_hearth_quest_chain_035.png",
              "Aktualny prototyp świata Mythbounds — wioska First Hearth i regionalny łańcuch zadań.", 6.5)

    title = doc.add_paragraph()
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.paragraph_format.space_before = Pt(8)
    title.paragraph_format.space_after = Pt(2)
    rr = title.add_run("GAME DESIGN DOCUMENT")
    set_run(rr, 22, True, DARK_BLUE)
    subtitle = doc.add_paragraph()
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    subtitle.paragraph_format.space_after = Pt(10)
    rr = subtitle.add_run("Wersja sponsorska 1.1")
    set_run(rr, 12, True, GOLD)

    meta = doc.add_table(rows=2, cols=3)
    meta.alignment = WD_TABLE_ALIGNMENT.CENTER
    meta.autofit = False
    values = [
        ("PROJEKT", "Mythbounds"),
        ("NARZĘDZIA", "CubeForge + Godot 4"),
        ("DATA", "16 lipca 2026"),
    ]
    for i, (label, value) in enumerate(values):
        c1 = meta.cell(0, i)
        c2 = meta.cell(1, i)
        set_cell_fill(c1, PALE)
        set_cell_margins(c1, 75, 80, 50, 80)
        set_cell_margins(c2, 60, 80, 75, 80)
        p1 = c1.paragraphs[0]
        p1.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r1 = p1.add_run(label)
        set_run(r1, 7.5, True, MUTED)
        p2 = c2.paragraphs[0]
        p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r2 = p2.add_run(value)
        set_run(r2, 9.5, True, INK)
    doc.add_paragraph()
    legal = doc.add_paragraph()
    legal.alignment = WD_ALIGN_PARAGRAPH.CENTER
    lr = legal.add_run("Materiał projektowy oparty na działającym prototypie 0.36. Zakres wdrożony i planowany został rozdzielony w rozdziale 20.")
    set_run(lr, 8.5, False, MUTED, italic=True)
    doc.add_page_break()

    # Restore running elements after the cover by introducing a new linked-off section.
    sec = doc.add_section(WD_SECTION.CONTINUOUS)
    sec.header.is_linked_to_previous = False
    sec.footer.is_linked_to_previous = False
    hp = sec.header.paragraphs[0]
    hp.alignment = WD_ALIGN_PARAGRAPH.LEFT
    rr = hp.add_run("MYTHBOUNDS   /   GAME DESIGN DOCUMENT")
    set_run(rr, 8, True, MUTED)
    set_page_number(sec.footer.paragraphs[0])


def build():
    doc = Document()
    configure_document(doc)
    add_cover(doc)

    doc.add_heading("Jak czytać ten dokument", level=1)
    p(doc, "Ten GDD łączy wizję produktu, zasady rozgrywki, architekturę zawartości i plan produkcji w jednym źródle prawdy. Powstał jako materiał do rozmów ze sponsorem, partnerem wydawniczym lub przyszłym członkiem zespołu. Nie zastępuje kosztorysu ani harmonogramu kontraktowego, ale pokazuje, czym Mythbounds ma być, co już istnieje i jaki jest bezpieczny porządek dalszej realizacji.", style="Lead")
    table(doc, ["Oznaczenie", "Znaczenie"], [
        ("WDROŻONE", "Funkcja istnieje w prototypie i przeszła co najmniej test funkcjonalny."),
        ("PROTOTYP", "Mechanika działa w ograniczonej, testowej formie i wymaga rozszerzenia lub balansu."),
        ("ZATWIERDZONE", "Kierunek projektowy jest zaakceptowany, lecz nie musi być jeszcze zaimplementowany."),
        ("PÓŹNIEJ", "Rozszerzenie po ukończeniu pionowego wycinka i stabilnego co-opu."),
    ], [1.25, 5.1])
    callout(doc, "Zasada uczciwej prezentacji", "Zrzuty ekranu pochodzą z bieżącego prototypu. Liczby oznaczone jako wartości testowe są punktami startowymi do balansu, a nie obietnicą finalnej wersji.", PALE_GOLD, GOLD)
    doc.add_heading("Spis treści", level=2)
    toc = doc.add_paragraph()
    add_field(toc, 'TOC \\o "1-3" \\h \\z \\u')

    section_title(doc, "00", "Streszczenie wykonawcze", "Mythbounds ma zamienić samotną podróż przez kolorowy voxelowy świat w przygodę, o której gracze opowiadają sobie po sesji.")
    doc.add_heading("Jedno zdanie", level=2)
    callout(doc, "Pitch", "Mythbounds to lekkie, zwinne voxelowe action RPG do gry solo lub w hostowanym co-opie dla maksymalnie 8 graczy, łączące swobodę eksploracji proceduralnych krain z klasami, profesjami, znaczącym lootem i regionalnymi przygodami.", PALE_BLUE, BLUE)
    doc.add_heading("Obietnica dla gracza", level=2)
    p(doc, "Gracz wyrusza z bezpiecznej wioski, wybiera kierunek po sylwetkach terenu, wspina się na skały i drzewa, odkrywa dzikie studnie, obozowiska, kapliczki, patrole oraz wejścia do dungeonów. Po drodze rozwija broń przez używanie, zbiera rośliny i minerały, poznaje receptury, buduje obóz i przygotowuje się do finału krainy. Region kończy się mocnym celem i naturalnym prowadzeniem ku następnej wyprawie, lecz świat nie zamienia się w listę ikon do odhaczenia.")
    doc.add_heading("Dlaczego projekt może znaleźć odbiorców", level=2)
    bullets(doc, [
        "Czytelny wizualnie, przyjazny styl voxelowy pozwala budować rozpoznawalne postacie i świat przy rozsądnym budżecie assetów.",
        "Podróż, krótki pasek zdolności i walka oparta na ruchu obniżają próg wejścia, a statystyki, buildy, profesje i rzadki loot dają długoterminową głębię.",
        "Hostowany co-op do 8 osób obsługuje pary i większe grupy znajomych bez kosztu infrastruktury dużego MMO.",
        "Własny pakiet CubeForge skraca drogę od modelu voxelowego do gotowego przedmiotu, postaci, receptury, animacji lub obiektu świata.",
        "Projekt jest rozwijany z myślą o słabszych komputerach, co poszerza potencjalną grupę odbiorców.",
    ])
    doc.add_heading("Zakres pierwszego produktu", level=2)
    table(doc, ["Element", "Cel pierwszego kompletnego wydania"], [
        ("Tryb", "Single player i hostowany co-op dla 2–8 graczy; host + maksymalnie 7 gości."),
        ("Świat", "3 pełne biomy, proceduralne regiony, wioski, dungeony i regionalne finały."),
        ("Postacie", "5 ras docelowych; jako pierwsza produkowana rasa Purrian. Dwa kosmetyczne typy sylwetki."),
        ("Klasy", "6 rodzin i 12 specjalizacji; po 6 zdolności specjalizacji oraz 4 sloty aktywne."),
        ("Rozwój", "Poziomy, talenty, biegłość broni i Defense, 6 profesji, przedmioty do Mystic."),
        ("Platforma", "Windows PC; Godot 4 Compatibility; docelowo co najmniej 30 FPS na Intel UHD 620."),
    ], [1.35, 5.0])

    section_title(doc, "01", "Tożsamość produktu", "Inspiracja jest punktem odniesienia dla odczuć, ale wszystkie nazwy, assety, UI, fabuła i rozwiązania produkcyjne pozostają autorskie.")
    doc.add_heading("Pozycjonowanie", level=2)
    p(doc, "Mythbounds czerpie z lekkości eksploracji i zwinności klasycznych voxelowych action RPG oraz z czytelnego rozwoju postaci znanego z MMORPG. Nie jest jednak klonem zawartości: własne rasy, klasy, modele, tekstury, muzyka, mapy, nazewnictwo i zasady regionalne tworzą oddzielną markę. Najważniejsze jest odczucie wolnej wyprawy — gracz widzi coś interesującego na horyzoncie i może tam dotrzeć bez prowadzenia za rękę.")
    doc.add_heading("Sześć filarów", level=2)
    table(doc, ["Filar", "Konsekwencja projektowa"], [
        ("Podróż przed checklistą", "Krajobraz, sylwetki i ciekawość są ważniejsze niż komplet ikon na mapie."),
        ("Zwinna walka", "Celowanie, unik, blok, pozycjonowanie i combo są ważniejsze niż długa rotacja."),
        ("Regionalna tożsamość", "Biom zmienia zasoby, muzykę, niebo, zagrożenia, dungeon i przebieg finału."),
        ("Wiele małych progresji", "Poziom, talenty, broń, Defense i profesje rozwijają się równolegle."),
        ("Loot zmienia decyzje", "Przedmiot łączy bazę, statystyki, afiksy, efekt i źródło; kolor sam nie wystarcza."),
        ("Co-op z uczciwą nagrodą", "Zwykły loot jest szybki i wspólny, a boss zapewnia osobisty claim."),
    ], [1.7, 4.65])
    doc.add_heading("Ton i styl", level=2)
    bullets(doc, [
        "Kolorowy, ciepły, przygodowy świat z kontrastującymi mrocznymi i wulkanicznymi krainami.",
        "Postacie sympatyczne i zwarte, z twarzą budowaną delikatnym układem kolorów; bez wystających gałek ocznych i groteskowych detali.",
        "Większa rozdzielczość voxelowa niż we wczesnych placeholderach, ale nadal czytelna z kamery trzecioosobowej.",
        "Angielski język interfejsu i gry; dokumentacja produkcyjna może pozostać polska.",
        "Humor wynika ze świata i zachowań — na przykład armia dziesięciu totemów — lecz nie niszczy tonu przygody.",
    ])

    section_title(doc, "02", "Gracz, grupa docelowa i rytm sesji", "Projekt ma działać jako odprężająca samotna wyprawa i jako żywa przygoda dla drużyny liczącej do 8 osób.")
    doc.add_heading("Docelowi gracze", level=2)
    bullets(doc, [
        "Osoby lubiące eksplorację, proceduralne światy i samodzielne wyznaczanie celu.",
        "Gracze, którzy chcą lekkiej walki action, ale cenią statystyki, klasy, profesje i polowanie na loot.",
        "Pary i grupy do 8 znajomych szukające kooperacji bez obowiązku utrzymywania stałego serwera.",
        "Użytkownicy słabszych laptopów, dla których współczesne wysokobudżetowe RPG bywają niedostępne sprzętowo.",
    ])
    doc.add_heading("Rytm 30–45 minut", level=2)
    numbered(doc, [
        "Wejście do krainy, zmiana muzyki, skyboxu i mgły oraz krótki napis z nazwą regionu.",
        "Odczytanie terenu, wybór widocznej sylwetki i pierwsze odkrycie: wioska, patrol, droga lub dziki punkt zainteresowania.",
        "Zbieranie zasobów, rozwój profesji i poprawa wyposażenia podczas naturalnej podróży.",
        "Regionalny problem: obóz wroga, ratunek, miniboss, wydarzenie środowiskowe albo eksploracja ruin.",
        "Przygotowanie obozu, crafting, odpoczynek lub powrót do wioski.",
        "Dungeon albo finał regionu i osobista nagroda dla każdego uczestnika.",
        "Wskazówka prowadząca do sąsiedniej krainy, z możliwością pozostania i dalszej eksploracji.",
    ])
    callout(doc, "Ważne", "Quest regionalny daje kierunek i kontekst, lecz nie odkrywa całej mapy. Mythbounds ma nagradzać obserwację i ciekawość, nie wyłącznie podążanie za markerem.", PALE_GOLD, GOLD)

    section_title(doc, "03", "Architektura świata proceduralnego", "Świat jest deterministyczny, strumieniowany chunkami i podzielony na krainy o własnej tożsamości.")
    doc.add_heading("Hierarchia", level=2)
    table(doc, ["Poziom", "Odpowiedzialność"], [
        ("World seed", "Powtarzalna baza generacji; połączona z wersją generatora."),
        ("Kraina / region", "Biom, poziom budżetu, wioska, dungeon, boss, regionalny quest i atmosfera."),
        ("Chunk", "Streamowany fragment terenu i dekoracji wokół aktywnych graczy."),
        ("POI", "Wioska, studnia, kapliczka, ruina, obozowisko, arena bossa lub wejście do dungeonu."),
        ("Delta zapisu", "Zmiany dokonane przez graczy; świat bazowy nie jest zapisywany jako pełna kopia."),
    ], [1.35, 5.0])
    p(doc, "Generacja używa world_seed, generator_version i współrzędnych regionu. Host jest właścicielem zmian świata. Dzięki temu klient może odtworzyć teren z tego samego seedu, a zapis przechowuje tylko aktywowane kapliczki, ukończone questy, opróżnione skrzynie, zmiany questowych blokad i inne różnice.")
    doc.add_heading("Wioski i drogi", level=2)
    bullets(doc, [
        "Standardowa kraina ma dokładnie jedną wioskę.",
        "Duża kraina może mieć dwie, jeśli poprawne miejsca dzieli co najmniej 6 chunków i każde leży minimum 3 chunki od granicy regionu.",
        "Gdy warunki nie są spełnione, generator zachowuje jedną osadę zamiast ściskać dwie.",
        "Wioska nie powstaje na lawie, stromym zboczu, arenie bossa, dungeonie ani nieprzekraczalnej przeszkodzie.",
        "Drogi łączą tylko wioski. Kapliczki, studnie, ruiny, dungeony i inne POI pozostają dzikimi odkryciami.",
        "Droga ma subtelnie inną teksturę, szare obrzeża i okresowe proste latarnie, aby nocą była bezpiecznym punktem orientacji.",
        "Fragment drogi może przechodzić przez jaskinię lub niebezpieczny przesmyk, lecz musi pozostać przejezdny i czytelny.",
    ])
    add_image(doc, SHOTS / "0.31" / "mythbounds_horizon_031.png",
              "Prototyp streamowanego horyzontu. Docelowo mgła maskuje granicę aktywnych chunków i wzmacnia skalę podróży.")
    doc.add_heading("Odległość od punktu startowego", level=2)
    p(doc, "Wewnętrzny budżet regionu rośnie wraz z odległością od miejsca startu. Przeciwnicy dostają mocniejsze statystyki, bardziej złożone zachowania i bogatsze pule dropu, ale HUD nie pokazuje liczby poziomu. Rosną również wymagania zbierania oraz tier lokalnych roślin, rud i receptur. Trudność ma być komunikowana kolorem, sylwetką, telegraphem i atmosferą.")

    section_title(doc, "04", "Biomy i atmosfera", "Każdy biom musi zmieniać rozgrywkę, nie tylko kolor podłoża.")
    table(doc, ["Biom", "Tożsamość", "Zawartość startowa"], [
        ("Verdant Forest", "Jasny las, polany, łagodne góry i rzeki.", "Zioła i rudy niskiego tieru, zwierzęta, bandyci, pierwszy klasyczny dungeon."),
        ("Gloamwood", "Mroczny las, chłodna paleta, gęsta mgła i przesączone światło.", "Przeklęte rośliny, grzyby, duchy, agresywne patrole, ruiny lub katakumby."),
        ("Ashen Caldera", "Lawa, popiół, skały wulkaniczne i gorące jaskinie.", "Ogniste stworzenia, rudy wysokiej temperatury, kuźnia/cytadela i tunele lawowe."),
    ], [1.25, 2.25, 2.85])
    p(doc, "Kontakt z lawą zadaje zatwierdzane przez hosta obrażenia na sekundę. Rzekę lawy można przeskoczyć albo szybko przekroczyć, ale nie wolno jej traktować jak zwykłej wody. Docelowo projekt może urosnąć do 10–20 biomów, lecz nowy biom wchodzi do produkcji dopiero, gdy ma własne zasoby, populację, muzykę, niebo, mgłę, wariant dungeonu i co najmniej jeden regionalny zwrot.")
    doc.add_heading("Warstwy atmosfery", level=2)
    bullets(doc, [
        "Łagodny crossfade muzyki podczas przekraczania granicy krainy.",
        "Blend skyboxu, koloru światła i mgły zamiast nagłego przełączenia.",
        "Warstwa zagrożenia nakładana na muzykę podróży przy patrolu, obozie, dungeonie lub bossie.",
        "Osobne akcenty dla wioski, nocy, obozu i ważnego odkrycia.",
        "Duży napis regionu nie zatrzymuje sterowania.",
        "Wszystkie utwory i efekty są autorskie albo posiadają licencję odpowiednią do sprzedaży gry.",
    ])

    section_title(doc, "05", "Wioski, NPC i dziki świat", "Wioska jest punktem usługowym i narracyjnym, a nie jedynym miejscem, w którym coś się dzieje.")
    doc.add_heading("Skład wioski", level=2)
    table(doc, ["NPC / obiekt", "Rola"], [
        ("Waystone / punkt odrodzenia", "Aktywacja miejsca powrotu po śmierci."),
        ("General Merchant", "Podstawowe zapasy, narzędzia podróży, sleeping bag lub namiot."),
        ("Trainer", "Reset talentów i specjalizacji za złoto."),
        ("Recipe Merchant", "Receptury zależne od regionu, profesji i reputacji/questu."),
        ("Blacksmith przy kowadle", "Stacja craftingu, materiały, naprawa lub usługi rozwoju broni."),
        ("Quest NPC", "Rozpoczyna, kontynuuje lub kończy regionalny łańcuch."),
    ], [1.8, 4.55])
    p(doc, "Wioska może należeć głównie do jednej rasy albo być mieszana. Jej skład wynika z regionu i seedu. NPC nie stoją wyłącznie w menu: blacksmith pracuje przy kowadle, kupiec ma stoisko, trainer znajduje się przy placu treningowym, a mieszkańcy poruszają się w prostym cyklu dnia.")
    add_image(doc, SHOTS / "0.35" / "mythbounds_first_hearth_quest_chain_035.png",
              "First Hearth w prototypie 0.35 — usługi, questowe NPC i rozpoznawalne punkty przestrzeni.")
    doc.add_heading("Patrole", level=2)
    bullets(doc, [
        "Patrol może być przyjazny, neutralny, agresywny albo rekrutowalny na czas bieżącej krainy.",
        "Z dystansu jego nastawienie jest nieznane; gracz widzi znak obserwacji i decyduje, czy podejść, śledzić czy zaatakować pierwszy.",
        "Każdy walczący NPC ma klasę i korzysta z tych samych rekordów kosztów, cooldownów oraz telegraphów co gracz.",
        "Przyjazna grupa może dać quest, ostrzeżenie, wskazówkę lub tymczasowego towarzysza.",
        "Wrogi patrol może przerwać sen w lesie lub na pustkowiu; skład powinien łączyć role, na przykład Fighter + Acolyte + Hunter.",
    ])
    doc.add_heading("Dziko występujące punkty", level=2)
    p(doc, "Kapliczki, studnie, źródła wody, ruiny, obozowiska, wejścia do dungeonów i areny bossów nie są przyczepione do sieci dróg. Gracz ma je odkrywać. Studnia lub naturalne źródło pozwala napełnić pojemnik; woda służy recepturom, obozowi, alchemii oraz przyszłym reakcjom środowiskowym.")

    section_title(doc, "06", "Ruch, wspinanie i obozowanie", "Poruszanie się jest częścią przyjemności, a nie tylko drogą między walkami.")
    doc.add_heading("Zestaw podstawowy", level=2)
    table(doc, ["Akcja", "Sterowanie", "Zasada"], [
        ("Ruch", "WASD", "Responsywne sterowanie względem kamery."),
        ("Sprint", "Shift", "Zużywa staminę ruchową; nie zajmuje slotu zdolności."),
        ("Skok", "Space", "Pozwala utrzymać tempo i pokonywać niewielkie szczeliny."),
        ("Automatyczny krok", "Pasywnie", "Wejście na przeszkodę wysokości jednego voxela bez zatrzymania."),
        ("Unik / przewrót", "MMB (kliknięcie rolki)", "Krótka mobilność defensywna z czytelnym oknem i kosztem staminy."),
        ("Wspinanie", "Ctrl + kierunek przy ścianie", "Wspinanie po skałach, drzewach i przygotowanych powierzchniach."),
        ("Kamera", "Mysz", "Swobodny obrót trzecioosobowy; kursor zwalniany w menu."),
    ], [1.5, 1.15, 3.7])
    doc.add_heading("Zdolności podróżne", level=2)
    bullets(doc, [
        "Wspinanie po skałach, drzewach i przygotowanych ścianach.",
        "Pływanie, a później sterowanie łodzią.",
        "Skradanie do omijania patroli albo przygotowania pierwszego ataku.",
        "Lotnia jako późniejsze rozszerzenie eksploracji.",
        "Zdolności podróżne mają własne odblokowania lub punkty przygody i nie zajmują paska klasowego.",
    ])
    doc.add_heading("Kontrolowana interakcja ze światem", level=2)
    p(doc, "Mythbounds nie jest survivalem z pełną destrukcją. Drzew nie można ścinać, a ziemi i skał nie da się dowolnie kopać. Materiały zbiera się z luźnych kamieni, martwego drewna, roślin, żył i autorskich złóż. Ładunki wybuchowe mogą usuwać wyłącznie oznaczone blokady przy jaskiniach lub sekretach i nie tworzą trwałych dziur w dowolnym chunku.")
    doc.add_heading("Obóz i sen", level=2)
    table(doc, ["Obiekt", "Działanie"], [
        ("Ognisko", "Światło, podstawowy crafting, gotowanie i punkt odpoczynku."),
        ("Sleeping bag", "Słabsza jakość snu i większa szansa przerwania."),
        ("Namiot", "Lepszy odpoczynek, mniejsze ryzyko spotkania i większy komfort grupy."),
    ], [1.45, 4.9])
    p(doc, "Podczas odpoczynku noc płynie pięć razy szybciej. Sen może przerwać zwierzę, patrol lub spotkanie charakterystyczne dla biomu. W co-opie przyspieszenie czasu wymaga zgody wszystkich żywych graczy albo przebywania pozostałych w bezpiecznym stanie odpoczynku.")

    section_title(doc, "07", "System walki", "Walka ma być szybka, czytelna i wystarczająco elastyczna, aby dobry gracz mógł mierzyć się z trudniejszym celem.")
    doc.add_heading("Rdzeń sterowania bojowego", level=2)
    bullets(doc, [
        "Podstawowy atak pod lewym przyciskiem myszy, niezależnie od paska zdolności.",
        "Prawy przycisk myszy obsługuje kontekstowy blok, parowanie albo akcję broni; Perfect Guard nagradza precyzyjne okno.",
        "Pasek ma 4 przypisywalne sloty. Specjalizacja oferuje sześć zdolności, więc gracz buduje własny, czytelny zestaw.",
        "Sprint, skok, unik, wspinanie i inne akcje podróżne pozostają poza paskiem.",
        "Animacje, hitboxy, dźwięki i VFX są krótkie oraz czytelne przy wielu celach.",
        "Host zatwierdza trafienie, koszt, cooldown, obrażenia, leczenie, śmierć i loot.",
    ])
    doc.add_heading("Kolor zagrożenia", level=2)
    table(doc, ["Kolor", "Znaczenie dla gracza"], [
        ("Szary", "Trywialny cel lub małe zwierzę; mała albo zerowa nagroda."),
        ("Zielony", "Łatwy przeciwnik."),
        ("Żółty", "Równorzędne wyzwanie."),
        ("Pomarańczowy", "Trudny; wymaga dobrego użycia mechanik, buildu lub grupy."),
        ("Czerwony", "Skrajnie trudny; przygotowanie, co-op lub bardzo dobra gra."),
        ("Niebieski", "Rozpoznany przyjazny NPC."),
    ], [1.2, 5.15])
    doc.add_heading("Pressure combo", level=2)
    p(doc, "Pomarańczowy lub czerwony przeciwnik może początkowo niemal odbijać surowe obrażenia. Kolejne poprawne trafienia bez przerwy budują pressure_combo i przełamują część regionalnej odporności. Pomarańczowy cel pozwala stopniowo odzyskać pełne normalne obrażenia; czerwony przechodzi od śladowych do użytecznych, lecz nadal obniżonych wartości.")
    callout(doc, "Reguła", "effective_damage = normal_damage × threat_penalty × combo_break_multiplier", PALE_BLUE, BLUE)
    bullets(doc, [
        "Trafienie, unik lub zdolność podtrzymują combo; mocny otrzymany cios albo zbyt długa przerwa je resetują.",
        "Okno podtrzymania delikatnie skraca się przy wysokim combo, ale zawsze mieści pełne okno najwolniejszej dozwolonej broni.",
        "Wartości testowe: 2,2 s do 19 combo; 1,8 s dla 20–49; 1,5 s od 50, skalowane tempem broni.",
        "Combo nie omija mechanicznego immunitetu, fazy niewrażliwości ani braku wymaganego narzędzia.",
    ])
    doc.add_heading("Typy obrażeń i reakcje", level=2)
    table(doc, ["Rodzina", "Typy / reakcje"], [
        ("Fizyczne", "Slashing, piercing i blunt; zbroja i rodzaj celu wpływają na efektywność."),
        ("Magiczne/żywiołowe", "Light, void, blood, fire, water, frost, lightning, nature i poison."),
        ("Stany", "Burning, Wet i Shocked jako pierwszy zestaw reakcji."),
        ("Przykładowa synergia", "Wet + Lightning = 1,25× obrażeń; Wet gasi Burning; Fire usuwa Wet; Wet + Frost może zamrozić."),
    ], [1.65, 4.7])
    p(doc, "System reakcji jest zaplanowany jako warstwa po ustabilizowaniu podstawowej walki. Nie może zmienić każdej walki w obowiązkową sekwencję jednego zestawu żywiołów; odporności i cooldowny utrzymują różnorodność.")

    section_title(doc, "08", "Rozwój postaci", "Poziom postaci jest tylko jedną z kilku nakładających się progresji.")
    doc.add_heading("Poziomy i talenty", level=2)
    bullets(doc, [
        "Początkowy maksymalny poziom: 50.",
        "Postać zaczyna bez nauczonych aktywnych zdolności, ale z 1 niewydanym punktem na poziomie 1.",
        "Każdy kolejny poziom daje 1 character_point.",
        "Punkty trafiają do krótkiego drzewka klasy, specjalizacji albo przygody.",
        "Węzły mogą mieć kilka rang, lecz unikamy dziesiątek pustych premii +1%.",
        "Specjalizacja odblokowuje się docelowo na poziomie 10.",
        "Klasa jest stała po utworzeniu postaci; specjalizację i talenty można zmienić u trainera za złoto.",
    ])
    doc.add_heading("Biegłość broni 1–300", level=2)
    p(doc, "Udane trafienia odpowiednią rodziną broni rozwijają jej biegłość. Postęp jest ograniczony przy szarych przeciwnikach i nie występuje przy uderzaniu bezpiecznego obiektu. Biegłość daje niewielką, kontrolowaną poprawę celności, stabilności lub obrażeń; nie zastępuje poziomu, statystyk i jakości przedmiotu. Gracz może rozwijać broń, której aktualnie używa, nawet jeśli nie jest to optymalny wybór klasy.")
    doc.add_heading("Defense 1–300", level=2)
    p(doc, "Defense rośnie po otrzymaniu lub poprawnym zablokowaniu niezerowych obrażeń od zielonego lub silniejszego przeciwnika. Środowisko, samookaleczenie, sojusznik oraz wielokrotne ticki tego samego efektu nie służą do farmienia. Korzyść obejmuje niewielką redukcję fizyczną, blok i odporność na stagger, z twardym limitem zapobiegającym nieśmiertelności.")
    doc.add_heading("Statystyki", level=2)
    table(doc, ["Statystyka", "Efekt uniwersalny"], [
        ("Strength", "Moc fizyczna, udźwig i wkład do klas opartych na sile."),
        ("Agility", "Ruch, unik oraz wkład do klas zwinnościowych; działa użytecznie na każdej klasie."),
        ("Intellect", "Mana, moc zdolności magicznych i efektywność części leczenia."),
        ("Stamina", "Maksymalne zdrowie."),
        ("Spirit", "Regeneracja zdrowia i zasobu klasowego."),
        ("Secondary", "Critical Strike, Haste, Mastery, Versatility, Armor oraz warunkowe Dodge/Block/Parry."),
    ], [1.45, 4.9])
    p(doc, "Każda dozwolona statystyka ma widoczny efekt na każdej klasie, ale profil klasy określa jej ofensywną wagę. Interfejs pokazuje zarówno efekt ogólny, jak i wkład do class_power, dzięki czemu nietypowy przedmiot nie jest automatycznie bezużyteczny, lecz gracz rozumie koszt kompromisu.")

    section_title(doc, "09", "Rasy i personalizacja postaci", "Modularne assety pozwalają tworzyć dużą różnorodność bez budowania każdej postaci od zera.")
    doc.add_heading("Zakres", level=2)
    bullets(doc, [
        "Docelowo 5 ras w podstawowym zestawie; pierwszą produkowaną i referencyjną rasą są Purrianie.",
        "Każda rasa otrzymuje stałą pasywkę oraz odrębną tożsamość wizualną. Racial active może pojawić się później, ale nie może być obowiązkowym źródłem DPS.",
        "Body Type 1 i Body Type 2 są kosmetyczne i nie zmieniają hitboxu, statystyk ani dostępu do pancerza.",
        "Cel zawartości: około 20 fryzur i 20 wariantów twarzy na rasę, produkowanych stopniowo jako biblioteka modułów.",
        "Kolor włosów, oczu, skóry/futra i wybranych akcentów korzysta z kontrolowanej palety.",
    ])
    doc.add_heading("Język wizualny postaci", level=2)
    p(doc, "Sylwetka jest przyjazna, zwarta i czytelna. Twarz powstaje z delikatnych płaskich układów voxelowych, bez wypukłych gałek ocznych. Wyższa rozdzielczość voxeli pozwala budować włosy, uszy, pysk, szal i detale ubioru bez utraty charakterystycznej prostoty. Zbroja, broń, peleryna i dodatki pojawiają się jako osobne moduły na gotowej bazie ciała.")
    table(doc, ["Moduł", "Wymagania produkcyjne"], [
        ("Baza ciała", "Jednakowy szkielet/sockety dla dwóch body types; zgodny hitbox."),
        ("Głowa/twarz", "Płaskie, subtelne rysy; warianty kompatybilne z fryzurami i hełmami."),
        ("Włosy/uszy/ogon", "Moduły rasowe z regułami ukrywania pod wyposażeniem."),
        ("Pancerz", "Osobne warstwy dla head, chest, hands, legs, feet, back i waist."),
        ("Broń/off-hand", "Sockety dłoni i pleców, pivot oraz animacje zależne od rodziny."),
    ], [1.55, 4.8])
    add_image(doc, SHOTS / "0.26" / "cubeforge_modeler_purrian.png",
              "Purrian HD w CubeForge Modeler — większa siatka, warstwy i podgląd 3D dla modularnych postaci.")

    section_title(doc, "10", "Klasy i specjalizacje", "Każda rodzina klas ma dwie specjalizacje; gracz może zbudować wygodny zestaw solo lub rolę silniejszą w grupie.")
    table(doc, ["Rodzina", "Specjalizacja A", "Specjalizacja B", "Główna fantazja"], [
        ("Warrior", "Weapon Master", "Berserker", "Mistrzostwo broni, blok, presja wręcz i agresja."),
        ("Shaman", "Spirit Shaman", "Elementalist", "Totemy, duchy, żywioły, wsparcie i ofensywa."),
        ("Priest", "Priest of Light", "Cult Priest", "Światło, bariery, klątwy, krew i void."),
        ("Mage", "Phase Mage", "Wizard", "Przestrzeń, czas, lód i różnorodna magia."),
        ("Ninja", "Shinobi", "Samurai", "Skradanie i shurikeny kontra parry i precyzyjne cięcia."),
        ("Wanderer", "Hunter", "Bard", "Pułapki i dystans kontra muzyczne wzmocnienia i kontrola."),
    ], [1.1, 1.25, 1.25, 2.75])
    p(doc, "Każda klasa ma być zdolna do samotnej gry. LMB buduje zasób wyłącznie po zatwierdzonym trafieniu, ładowany RMB zużywa 25–100, a z sześciu zdolności specjalizacji cztery trafiają na pasek. Sprint, unik i wspinanie używają osobnej fizycznej staminy.")
    doc.add_heading("Wspólny kontrakt zdolności", level=2)
    bullets(doc, [
        "Każda aktywna zdolność jest węzłem w drzewku albo odblokowaniem wynikającym z wcześniejszego węzła.",
        "Definicja zawiera koszt, cooldown, zasięg, telegraph, skalowanie, typ obrażeń/leczenia, animację i VFX.",
        "Te same rekordy mogą być używane przez gracza i NPC; host pozostaje źródłem prawdy.",
        "Nazwy i liczby zdolności w tym GDD są projektowe i podlegają testom balansu bez zmiany ich roli.",
    ])

    """
    section_title(doc, "11", "Fighter — Warrior i Berserker", "Fighter wybiera między technicznym mistrzostwem broni a ryzykowną, samonapędzającą się agresją.")
    doc.add_heading("Style broni", level=2)
    table(doc, ["Styl", "Tożsamość"], [
        ("1H + Shield", "Najlepszy blok, Shield Bash, bezpieczne utrzymanie pozycji."),
        ("Dual Wield", "Tempo, wiele trafień i łatwiejsze podtrzymanie pressure combo."),
        ("Two-Handed", "Wolne, ciężkie ciosy, stagger i największy pojedynczy hit."),
    ], [1.65, 4.7])
    p(doc, "Fighter korzysta z fizycznej staminy oraz zasobu specjalizacji: Resolve u Warriora i Rage u Berserkera. Przytrzymanie prawego przycisku myszy blokuje, a precyzyjny Perfect Guard otwiera kontratak. Styl broni modyfikuje wybrane zdolności zamiast tworzyć trzy oddzielne klasy.")
    doc.add_heading("Wspólne zdolności", level=2)
    table(doc, ["Zdolność", "Rola"], [
        ("Lunging Strike", "Doskok i cięcie; narzędzie wejścia w walkę."),
        ("Whirling Cut", "Krótki obrót trafiający cele dookoła."),
        ("Resolute Guard", "Wzmocniony blok i odporność na stagger."),
        ("Breaker Kick", "Szybkie przerwanie lub przełamanie obrony."),
    ], [1.75, 4.6])
    doc.add_heading("Warrior — mistrz broni", level=2)
    table(doc, ["Zdolność", "Koncept"], [
        ("Weapon Technique", "Zmienia się wraz z bronią: Shield Bash / Twin Flurry / Crushing Blow."),
        ("Counterstrike", "Natychmiastowa odpowiedź po Perfect Guard lub parry."),
        ("Rallying Cry", "Krótki bonus do stabilności i tempa dla siebie oraz pobliskiej grupy."),
        ("Master's Challenge", "Oznacza cel i zwiększa Resolve za poprawne reakcje na jego ataki."),
        ("Hold the Line", "Krótka strefa odporności na odrzut i redukcji staggeru."),
        ("Tactical Assault", "Sekwencja zależna od stylu broni; finał wykorzystuje zgromadzony Resolve."),
    ], [1.75, 4.6])
    doc.add_heading("Berserker", level=2)
    table(doc, ["Zdolność", "Koncept"], [
        ("Reckless Leap", "Agresywny skok w cel z obrażeniami obszarowymi."),
        ("Rampage", "Seria szybkich uderzeń napędzana Rage."),
        ("Blood Rush", "Tempo i ruch rosną, gdy zdrowie jest niskie."),
        ("Roar of Fury", "Odpycha słabsze cele i zwiększa generowanie Rage."),
        ("Blood Pact", "Kosztuje zdrowie, ale nie może zabić użytkownika; zamienia HP w krótki wzrost mocy."),
        ("Executioner's Fall", "Ciężki finisher silniejszy na osłabionych celach."),
    ], [1.75, 4.6])
    callout(doc, "Pasywka Berserkera", "Blood Feast leczy za 1% rzeczywistych obrażeń zadanych prawidłowym przeciwnikom. Nie działa na cele szare, obiekty treningowe ani obrażenia rekurencyjne i podlega limitowi leczenia na sekundę.", PALE_GOLD, GOLD)

    section_title(doc, "12", "Shaman — Spirit Shaman i Elementalist", "Totem może być bronią, ogniskiem taktycznym i źródłem celowo przesadzonej, lecz kontrolowanej zabawy.")
    doc.add_heading("Rodziny broni", level=2)
    table(doc, ["Zestaw", "Styl"], [
        ("Great Totem", "Dwuręczna pałka/totem, obrażenia blunt i silny stagger."),
        ("Totem Mace + Shield", "Jednoręczny totem i tarcza; bezpieczny frontliner."),
        ("One-Handed + Totem Focus", "Broń i totemiczny focus; szybsze rzucanie oraz kontrola."),
        ("Wolf Claws", "Walka szponami, szybkie combo i mobilny styl wręcz."),
    ], [2.0, 4.35])
    p(doc, "Shaman używa Spirit do czarów, natomiast sprint i unik nadal korzystają z fizycznej staminy. Trafiony LMB daje 10 Spirit, a ładowany Totemic Burst na RMB wydaje 25–100. Spirit Shaman nie jest czystym tankiem ani biernym healerem — ma narzędzia do samodzielnej walki i agresywnych totemów.")
    add_image(doc, SHOTS / "0.39" / "mythbounds_shaman_hud_039.png",
              "Shaman Runtime 0.39 — osobny Spirit, cztery aktywne sloty oraz lekki świat voxelowy na rendererze Compatibility.")
    doc.add_heading("Reguły totemów", level=2)
    bullets(doc, [
        "Pierwsze odblokowanie pozwala utrzymać 1 aktywny totem, w tym 1 danego typu.",
        "Rozwinięcia zwiększają budżet do 2, a głębokie talenty docelowo do 3–4 aktywnych totemów.",
        "Więcej identycznych totemów wymaga osobnego talentu; eksperymentalny build rojowy może powstać dopiero po benchmarkach hosta i Intel UHD 620.",
        "Każdy kolejny totem po bazowym czasie działa krócej, do minimum około 40% pierwotnej długości.",
        "Obrażenia totemów sumują się normalnie. Leczenie/regen tego samego typu działa tylko z najsilniejszego źródła.",
        "Tarcze sumują się w proporcji 100% + 50% + 25%, a kolejne odświeżają; łączny limit to około 2× bazowej tarczy.",
        "Host tworzy, aktualizuje i usuwa totemy, aby wszyscy gracze widzieli ten sam stan.",
    ])
    doc.add_heading("Stałe akcje i loadout", level=2)
    table(doc, ["Wejście", "Rola"], [
        ("LMB — Spirit Strike", "Podstawowy atak broni; tylko potwierdzone trafienie generuje 10 Spirit."),
        ("RMB — Totemic Burst", "Ładowana fala ducha zużywająca 25–100 Spirit."),
        ("Sloty 1–4", "Specjalizacja zna sześć zdolności, z których gracz przypisuje cztery."),
        ("Stamina ruchu", "Sprint, skok, unik i wspinanie pozostają niezależne od Spirit."),
    ], [1.85, 4.5])
    doc.add_heading("Spirit Shaman", level=2)
    table(doc, ["Zdolność", "Koncept"], [
        ("Spirit Bolt", "Pocisk ducha kosztujący 20 Spirit; trafienie zwraca 10."),
        ("Renewal Totem", "Po 3 s wykonuje duży pierwszy heal, potem słabsze pulsy. Duży heal może podnieść Downed."),
        ("Ancestral Wave", "Stożek raniący wrogów i lekko leczący sojuszników."),
        ("Wolf Claws", "Czasowo przyspiesza i wzmacnia Spirit Strike."),
        ("Spirit Link", "Łączy z jednym sojusznikiem i przekazuje mu część leczenia, bez dzielenia obrażeń."),
        ("Ancestor Stampede", "Ultimate: trzy widmowe fale biegną w linii i ranią cele."),
    ], [1.75, 4.6], 8.5)
    doc.add_heading("Elementalist", level=2)
    table(doc, ["Zdolność", "Koncept"], [
        ("Fire Totem", "Okresowo strzela do najbliższego celu i nakłada lekki Burning."),
        ("Chain Lightning", "Błyskawica przeskakuje przez maksymalnie cztery cele; Wet zwiększa obrażenia ×1,25."),
        ("Tidal Wave", "Szeroka fala w linii, obrażenia, odepchnięcie lekkich celów i Wet."),
        ("Stone Spikes", "Linia kolców po czytelnym telegraphie, obrażenia i stagger."),
        ("Storm Step", "Krótki doskok o 4 metry zostawiający jedno wyładowanie."),
        ("Elemental Convergence", "Ultimate: kolejne impulsy ognia, wody i błyskawicy uruchamiają reakcje."),
    ], [1.75, 4.6])
    callout(doc, "Wskrzeszenie", "Talent Ancestral Recall pozwala Shamanowi wskrzesić Dead po 8-sekundowej, przerywalnej inkantacji z wysokim kosztem i długim cooldownem. Zwykłe większe leczenie może podnieść Downed bez tego talentu.", PALE_BLUE, BLUE)
    callout(doc, "Stan runtime 0.39", "Obie specjalizacje, 12 zdolności, cztery aktywne sloty, ładowany RMB, totemy i reakcja Wet + Lightning działają w pionowym wycinku. Pełna regresja przechodzi 66/66, a kontroler Shamana 59/59.", PALE_GREEN, GREEN)

    section_title(doc, "13", "Acolyte — Priest i Cult Priest", "Światło buduje ratunek i barierę; kult zamienia zdrowie, klątwy i macki w ryzykowną ofensywę.")
    doc.add_heading("Broń i zasoby", level=2)
    bullets(doc, [
        "Staff — bezpieczny dystans i mocniejsze rzucanie.",
        "Scepter + Book/Relic — szybsza kontrola, tarcze i efekty wsparcia.",
        "Ceremonial Blade + Book — krótszy dystans, krew i agresywny Cult build.",
        "Priest używa Mana i buduje do 3 Grace. Cult Priest buduje Corruption 0–100; tylko część zaklęć kosztuje zdrowie i żadne nie może samodzielnie zabić użytkownika.",
        "Podstawowy atak jest krótkim świetlistym pociskiem przypominającym blaster: złoto-biały u Priesta, czerwono-fioletowy u Cult Priest.",
    ])
    doc.add_heading("Wspólne zdolności", level=2)
    table(doc, ["Zdolność", "Wariant"], [
        ("Mend", "Podstawowe leczenie pojedynczego celu."),
        ("Protective Ward", "Krótka tarcza chroniąca przed następnym pakietem obrażeń."),
        ("Purging Light / Profane Purge", "Usunięcie wybranego efektu; wariant kultu może przenieść koszt."),
        ("Judgment Ray / Umbral Ray", "Szybki promień ofensywny."),
    ], [2.4, 3.95])
    doc.add_heading("Priest", level=2)
    table(doc, ["Zdolność", "Koncept"], [
        ("Greater Restoration", "Duże leczenie typu major_heal; może podnieść Downed."),
        ("Aegis of Dawn", "Mocna, krótkotrwała bariera."),
        ("Searing Halo", "Ofensywna aura światła wokół Priesta."),
        ("Beacon of Hope", "Oznacza sojusznika i wzmacnia kierowane w niego leczenie."),
        ("Dawnfall", "Uderzenie światła z czytelnym telegraphem i obrażeniami obszarowymi."),
        ("Return to Light", "Talent wskrzeszenia Dead: długa inkantacja, wysoki koszt i cooldown."),
    ], [1.75, 4.6])
    doc.add_heading("Ultimate: Fountain of Dawn", level=2)
    p(doc, "Priest ustawia Fontannę Światła na 7 sekund. Bezpośrednie leczenia rzucone na fontannę są magazynowane. Po zakończeniu każdy sojusznik w zasięgu otrzymuje zgromadzoną wartość; nadleczenie zamienia się w Radiant Overflow Shield, która powoli zanika.")
    bullets(doc, [
        "Wystarczająco duży finałowy heal może podnieść Downed, ale nie Dead.",
        "Skopiowane, pośrednie i rekurencyjne leczenie nie ładuje fontanny ponownie.",
        "Pulsy Healing Stream Totem nie wybierają fontanny automatycznie.",
        "Jeżeli fontanna zostanie zniszczona, natychmiast uwalnia aktualnie zgromadzoną wartość.",
        "Wartość testowa tarczy ma limit 100% maksymalnego HP, a cooldown wynosi 2–3 minuty.",
        "Host przechowuje wartość zgromadzonego leczenia i rozstrzyga finał.",
    ])
    doc.add_heading("Cult Priest", level=2)
    table(doc, ["Zdolność", "Koncept"], [
        ("Umbral Lance", "Silny pocisk void i podstawowe źródło Corruption."),
        ("Withering Curse", "Klątwa osłabiająca cel i przygotowująca efekty po śmierci."),
        ("Blood Siphon", "Zadaje obrażenia i oddaje część jako zdrowie."),
        ("Dark Covenant", "Kosztuje HP, nie może zabić; wzmacnia kolejny zestaw zaklęć."),
        ("Ritual of Tendrils", "Przywołuje macki atakujące obszar."),
        ("Forbidden Return", "Talent wskrzeszenia Dead za zdrowie i manę; przerywalny cast i długi cooldown."),
    ], [1.75, 4.6])
    p(doc, "Creeping Communion daje około 15% szansy, że śmierć przeklętego prawidłowego celu stworzy mackę. Szare cele i zabójstwa dokonane przez macki nie uruchamiają kolejnej macki. Powtarzalny talent Abyssal Growth rozwija obrażenia, czas i wielkość bez sztywnego końca fantazji buildu.")
    callout(doc, "Skalowanie macek", "Na ekranie aktywne są początkowo maksymalnie 4 macki, technicznie około 12 na gracza. Nadmiarowe przywołania wzmacniają, odświeżają lub łączą istniejącą mackę w Abyssal Mass. Build może rosnąć, lecz nie tworzy setek kosztownych węzłów.", PALE_GOLD, GOLD)

    section_title(doc, "14", "Blade Adept i Wanderer", "Dwie rodziny są zatwierdzone na poziomie fantazji i otrzymają osobny przegląd pełnych drzewek po ustabilizowaniu pierwszych trzech klas.")
    doc.add_heading("Blade Adept", level=2)
    table(doc, ["Specjalizacja", "Kierunek"], [
        ("Ninja", "Niewidzialność, shuriken, trucizna, szybkie wejście i wyjście z walki, ataki od tyłu."),
        ("Samurai", "Katana, postawy, parowanie, kontratak, precyzyjne cięcia i rytm pojedynku."),
    ], [1.5, 4.85])
    doc.add_heading("Wanderer", level=2)
    table(doc, ["Specjalizacja", "Kierunek"], [
        ("Hunter", "Łuk lub kusza, pułapki, mobilna walka dystansowa, tropienie i kontrola wejść."),
        ("Bard", "Gitara/ukulele lub inny instrument, wzmocnienia grupy, osłabienia, fale dźwiękowe i wsparcie, które nadal potrafi walczyć solo."),
    ], [1.5, 4.85])
    p(doc, "Ich szczegółowe zdolności nie są sztucznie dopisywane wyłącznie po to, by powiększyć dokument. Kolejny etap projektowy powinien przejść przez ten sam proces co Fighter, Shaman i Acolyte: zasób, rodziny broni, cztery wspólne zdolności, sześć zdolności każdej specjalizacji, capstone, użyteczność solo i kontrakt dla NPC.")
    """

    section_title(doc, "11", "Kanoniczny system walki klas", "Prosta pętla LMB–zasób–RMB jest wspólna dla całego rosteru i pozwala graczowi szybko zrozumieć nową specjalizację.")
    table(doc, ["Wejście", "Reguła"], [
        ("LMB", "Podstawowy atak broni. Tylko trafienie potwierdzone przez hosta generuje zasób klasy."),
        ("RMB", "Ładowany mocny atak lub czar; koszt skaluje się od 25 do 100 zasobu."),
        ("4 sloty", "Gracz wybiera 4 z 6 zdolności specjalizacji; LMB i RMB nie zajmują slotu."),
        ("Ruch", "Shift: sprint, Space: skok, MMB: unik/fikołek, Ctrl: wspinanie; osobna fizyczna stamina."),
    ], [1.35, 5.0])
    callout(doc, "Stan implementacji", "Warrior/Weapon Master oraz obie specjalizacje Shamana mają kanoniczny runtime LMB–zasób–RMB i cztery aktywne sloty. Wszystkie 12 specjalizacji jest zdefiniowanych w danych i GDD, lecz pozostałych nie wolno przedstawiać jako grywalnych przed wdrożeniem, VFX, AI i testami co-op.", PALE_GOLD, GOLD)

    canonical_families = [
        ("12", "Warrior", "Rage", "Dual wield, 1H + shield albo broń dwuręczna.", [
            ("Weapon Master", "Adaptive Arsenal", "Charge; Whirlwind; Guard Break; Weapon Guard; Rallying Cry; Steel Tempest"),
            ("Berserker", "Bloodfueled", "Savage Leap; Blood Spin; Headlong Rush; Blood Price; Frenzy; Rampage"),
        ]),
        ("13", "Shaman", "Spirit", "Staff, claws, 1H + totem albo shield + totem.", [
            ("Spirit Shaman", "Ancestral Current", "Spirit Bolt; Renewal Totem; Ancestral Wave; Wolf Claws; Spirit Link; Ancestor Stampede"),
            ("Elementalist", "Elemental Residue", "Fire Totem; Chain Lightning; Tidal Wave; Stone Spikes; Storm Step; Elemental Convergence"),
        ]),
        ("14", "Priest", "Mana", "Staff albo wand + book/orb.", [
            ("Priest of Light", "Grace", "Light Lance; Greater Heal; Radiant Shield; Dawn Pulse; Beacon of Hope; Fountain of Dawn"),
            ("Cult Priest", "Whispering Growth", "Void Bolt; Blood Curse; Siphon Life; Grasping Tentacle; Blood Nova; Abyssal Bloom"),
        ]),
        ("15", "Mage", "Mana", "Staff albo wand + book/orb; powolna lewitacja jest zdolnością podróżną.", [
            ("Phase Mage", "Phase Momentum", "Spatial Fracture; Phase Lance; Frost Nova; Temporal Anchor; Blink; Rift Trail"),
            ("Wizard", "Spellcraft", "Prismatic Volley; Frozen Time Chains; Magic Missiles; Arcane Sweep; Spellstep; Prismatic Storm"),
        ]),
        ("16", "Ninja", "Focus", "Shinobi: dwa sztylety lub pazury. Samurai: jedna katana oburącz.", [
            ("Shinobi", "Openings", "Shuriken; Shadow Step; Smoke Bomb; Backstab; Vanish; Marked for Death"),
            ("Samurai", "Composure", "Iai Strike; Guard Stance; Countercut; Crescent Slash; Sky Splitter; One Moment, One Cut"),
        ]),
        ("17", "Wanderer", "Focus / Rhythm", "Hunter: bow/crossbow. Bard: jedna kategoria Instrument.", [
            ("Hunter", "Keen Pursuit", "Marked Shot; Ricochet Shot; Snare Trap; Evasive Shot; Piercing Volley; Rain of Arrows"),
            ("Bard", "Refrain", "Battle Anthem; Mending Melody; Lullaby; Crescendo; Dissonant Note; Grand Finale"),
        ]),
    ]
    for number, family, resource, weapons, specs in canonical_families:
        section_title(doc, number, family, f"Zasób: {resource}. {weapons}")
        table(doc, ["Specjalizacja", "Pasywka", "Sześć zdolności"], specs, [1.35, 1.35, 3.65], 8.3)
        if family == "Warrior":
            p(doc, "Berserker może płacić zdrowiem, ale żadna własna zdolność nie obniża HP poniżej 1. Trafienia odnawiają około 1% maksymalnego HP z limitem częstotliwości.")
        elif family == "Shaman":
            p(doc, "W runtime 0.39 trafiony LMB daje 10 Spirit, ładowany Totemic Burst na RMB wydaje 25–100, a każda specjalizacja zna sześć zdolności i wystawia cztery. Totemy używają twardego limitu instancji. Renewal Totem ma duży pierwszy puls po 3 sekundach, który może podnieść Downed. Wet zwiększa obrażenia Lightning ×1,25. Resurrection Dead wymaga talentu Ancestral Recall.")
            add_image(doc, SHOTS / "0.39" / "mythbounds_shaman_hud_039.png",
                      "Shaman Runtime 0.39 — osobny Spirit, cztery aktywne sloty i lekki HUD pionowego wycinka.")
            callout(doc, "Stan runtime 0.39", "Obie specjalizacje i 12 zdolności działają. Kontroler Shamana przechodzi 59/59, integracja klas 45/45, a pełna regresja 66/66.", PALE_GREEN, GREEN)
        elif family == "Priest":
            p(doc, "Fountain of Dawn magazynuje przez 7 sekund leczenie skierowane w fontannę, po czym leczy obszarowo i zamienia nadleczenie w zanikającą tarczę. Macki Cult Priesta skalują się przez wzmacnianie istniejących instancji po osiągnięciu limitu renderu.")
        elif family == "Mage":
            p(doc, "Rift Trail ma odnawiane ładunki: 1 na odblokowaniu, 2 po rozwoju, maksymalnie 3–4 z talentem. Ręcznie postawione szczeliny strzelają w kierunku kursora przy LMB lub rzucaniu czaru.")
        elif family == "Ninja":
            p(doc, "Smoke Bomb może otrzymać talent Toxic Smoke. Shinobi nie używa katany; Samurai nie używa dwóch krótkich katan ani przedmiotu w drugiej ręce.")
        else:
            p(doc, "Hunter początkowo nie ma stałego peta. Instrumenty Barda różnią się modelem i dźwiękiem; identyczne pieśni wielu Bardów nie stackują się.")

    section_title(doc, "18", "Powalenie, śmierć i wskrzeszenie", "Porażka w co-opie tworzy chwilę ratunku, zamiast natychmiast wyrzucać gracza z walki.")
    doc.add_heading("Stan Downed", level=2)
    bullets(doc, [
        "Przy 0 HP gracz przechodzi w Downed zamiast natychmiast umrzeć.",
        "Może czołgać się z około 25% normalnej prędkości.",
        "Bazowy bleedout trwa około 45 sekund; kolejne obrażenia skracają czas.",
        "Gracz może użyć Give Up, aby nie blokować sesji.",
        "Każda klasa może ręcznie podnieść Downed z bliska przez przerywaną akcję 5–6 sekund.",
        "Duży heal oznaczony major_heal od Shamana lub Priesta może podnieść Downed na dystans.",
    ])
    doc.add_heading("Stan Dead", level=2)
    p(doc, "Po wykrwawieniu gracz wybiera: czekać na resurrection, odrodzić się przy najbliższej aktywowanej kapliczce, wrócić do ostatniej związanej kapliczki albo skorzystać z wioski regionu, jeśli inny punkt nie istnieje. Wskrzeszenie Dead wymaga talentu Shamana lub Priesta, około 8 sekund inkantacji, wysokiego kosztu i długiego cooldownu.")
    table(doc, ["Powrót", "Konsekwencja"], [
        ("Wskrzeszenie przez sojusznika", "Brak straty złota i XP; około 60 s osłabienia po powrocie."),
        ("Kapliczka / wioska", "Około 3% niesionego złota i 5% XP bieżącego poziomu."),
        ("Ochrona progresji", "Gracz nigdy nie traci poziomu, talentów, profesji, Defense ani biegłości broni."),
    ], [2.15, 4.2])

    section_title(doc, "16", "Przedmioty, wyposażenie i ekonomia lootu", "Przedmiot ma historię pochodzenia, rolę w buildzie i czytelną wartość społeczną w co-opie.")
    doc.add_heading("Sloty", level=2)
    p(doc, "Docelowe sloty noszone to: head, back (szal lub peleryna), neck, chest, waist, legs, hands, feet, ring_1, ring_2 i trinket_1. Weapon i off_hand istnieją osobno. Drugi trinket może pojawić się dopiero po testach czytelności buildu. Wyposażenie jest widoczne na modularnym modelu postaci wszędzie tam, gdzie nie niszczy czytelności sylwetki.")
    doc.add_heading("Rzadkości", level=2)
    table(doc, ["Rarity", "Kolor", "Zasada"], [
        ("Trash", "Szary", "Niska wartość lub materiał do sprzedaży/przetopu."),
        ("Common", "Biały", "Prosta baza bez istotnych afiksów."),
        ("Uncommon", "Zielony", "Pierwsze czytelne afiksy."),
        ("Rare", "Niebieski", "Lepszy budżet i kombinacje statystyk."),
        ("Epic", "Fioletowy", "Silna tożsamość, specjalny drop lub receptura."),
        ("Legendary", "Złoty", "Ekstremalnie rzadki proceduralny world drop lub ręcznie przypisany przedmiot bossa; osobiste efekty."),
        ("Mystic", "Czerwony", "Zawsze ręcznie zaprojektowany model, nazwa, historia, źródło i efekt; może mieć aurę drużynową."),
    ], [1.25, 0.85, 4.25], 8.4)
    doc.add_heading("Legendary", level=2)
    bullets(doc, [
        "Głównie proceduralny world drop, orientacyjnie 1 na 100 000 prawidłowych losowań.",
        "Może wypaść dla innej klasy niż aktualna i jest swobodnie handlowany.",
        "Efekty obejmują on_hit, on_crit, on_block, on_dodge, on_kill lub low_health, ale nie stałą aurę drużynową.",
        "Customowe Legendary mogą być przypisane do konkretnego bossa.",
        "Wszyscy gracze widzą złoty promień i komunikat o dropie; host przydziela właściciela.",
    ])
    doc.add_heading("Mystic", level=2)
    bullets(doc, [
        "Zawsze ręcznie zaprojektowany i powiązany z bossem, dungeonem, questem albo wydarzeniem.",
        "Może posiadać efekt lub aurę dla całej drużyny.",
        "Wszyscy widzą czerwony promień i komunikat o dropie.",
        "Przedmiot jest przypisany, ale przez 30 minut może być przekazany uczestnikowi tego samego spotkania; później wiąże się na stałe.",
    ])
    doc.add_heading("Generator", level=2)
    callout(doc, "Formuła", "baza przedmiotu + budżet krainy + rarity + pula afiksów typu/biomu + opcjonalna reguła unikalna + przyszłe sockety", PALE_BLUE, BLUE)
    p(doc, "Przedmiot proceduralny przechowuje seed albo ostateczny zestaw pól, aby host i klient zobaczyli identyczny wynik. Gemy i 0–2 sockety są późniejszym etapem, po stabilizacji afiksów oraz ekranu porównania.")
    doc.add_heading("Zwykły i bossowy loot", level=2)
    table(doc, ["Źródło", "Reguła co-op"], [
        ("Zwykły przeciwnik", "Jeden wspólny drop. Pierwszy prawidłowy pickup wygrywa; host atomowo blokuje duplikację."),
        ("Boss / finał", "Jedna skrzynia spotkania, ale osobny personal_loot_claim dla każdego uprawnionego uczestnika."),
        ("Reconnect", "Claim zapisuje się przed pokazaniem wyniku i przeżywa krótkie rozłączenie."),
        ("Uprawnienie", "Obecność oraz minimalny wkład w obrażenia, leczenie lub wsparcie; wejście po śmierci bossa nie wystarcza."),
    ], [1.55, 4.8])

    section_title(doc, "17", "Profesje, zasoby, receptury i consumables", "Każda klasa może zbierać, uczyć się i wytwarzać — profesje rozwijają się poprzez używanie.")
    table(doc, ["Profesja", "Typ", "Przykładowa rola"], [
        ("Mining", "Gathering", "Rudy i kamienie z gór, jaskiń i złóż właściwych biomowi."),
        ("Herbalism", "Gathering", "Rośliny o tierach, wymaganiach i występowaniu regionalnym."),
        ("Fishing", "Secondary", "Ryby, składniki gotowania/alchemii i odkrycia przy wodzie."),
        ("First Aid", "Secondary", "Bandaże z lnu, ziół i materiałów; użyteczne dla każdej klasy."),
        ("Alchemy", "Crafting", "Mikstury natychmiastowe i długotrwałe toniki."),
        ("Blacksmithing", "Crafting", "Broń, pancerz, komponenty i przetwarzanie rud przy kowadle."),
    ], [1.35, 1.25, 3.75])
    p(doc, "Każda profesja rozwija się w zakresie 1–100. Receptura zawiera profession_id, required_skill, składniki, ilości, stację i wynik. Może być znana od początku, odblokowana progiem profesji, kupiona u merchanta, otrzymana z zadania albo wylosowana z potwora lub bossa.")
    doc.add_heading("Tier zasobów", level=2)
    p(doc, "Roślina, żyła lub łowisko ma biom, tier i wymagany poziom profesji. Wyższe tiery pojawiają się dalej od punktu startowego i w trudniejszych krainach. Gracz może zobaczyć zbyt trudny zasób i zapamiętać miejsce, ale nie zbierze go przed wymaganym progiem.")
    doc.add_heading("Kreator receptur", level=2)
    p(doc, "CubeForge pozwala zdefiniować materiały, a następnie zbudować recepturę przez dodanie ilości składników — przykładowo 3 jednostki złota i 6 jednostek lnianej tkaniny — stacji, czasu, wymaganej profesji i wyniku. Walidator wykrywa brakujące ID, cykle, niemożliwe składniki i wynik bez definicji przedmiotu.")
    doc.add_heading("Mikstury", level=2)
    bullets(doc, [
        "Mikstura natychmiastowa może mieć około 10 sekund użycia, ale gracz zachowuje ruch; trafienie może przerwać lub opóźnić proces zależnie od typu.",
        "Toniki długotrwałe mogą działać około 60 minut aktywnej rozgrywki i są rzadziej używane, aby ograniczyć spam.",
        "Kilka wariantów wizualnych wystarcza dla podstawowych mikstur; różnice wynikają głównie z koloru, ikony i efektu.",
        "Host zatwierdza rozpoczęcie, zakończenie, zużycie przedmiotu i czas buffa.",
    ])
    add_image(doc, SHOTS / "0.26" / "mythbounds_professions.png",
              "Działający prototyp menu Professions — wszystkie profesje są dostępne dla każdej klasy.")

    section_title(doc, "18", "Questy, dungeony i bossowie", "Regionalna przygoda powinna mieć autorski przebieg, ale generator musi gwarantować wykonalność.")
    doc.add_heading("Quest Chain Manager", level=2)
    p(doc, "Quest ma unikalne ID, NPC startowego, warunki, cele, nagrody, NPC końcowego oraz listę następnych questów. Projektant może wskazać, że po oddaniu zadania gracz otrzymuje kolejny quest u innego NPC. Walidator sprawdza brakujące odwołania, pętle bez wyjścia, nieosiągalne zadania i konflikt nagród. System obsługuje questy startowe, poboczne, regionalne i finałowe.")
    doc.add_heading("Dungeony", level=2)
    bullets(doc, [
        "Dungeon jest fizycznym budynkiem albo czytelnym wejściem w świecie, nie pozycją w menu.",
        "Standardowy wariant może mieć wysoki dach, piętra i zejście pod ziemię.",
        "Moduły zależą od biomu: leśna świątynia, katakumby Gloamwood, kuźnia Ashen Caldera; później na przykład gigantyczna pustynna piramida z labiryntem.",
        "Generator składa moduły z gwarantowaną ścieżką wejście → cele → boss → wyjście oraz opcjonalnymi odnogami.",
        "Region ma 1 główny dungeon i konfigurowalną szansę na drugi opcjonalny.",
    ])
    add_image(doc, SHOTS / "0.26" / "mythbounds_dungeon.png",
              "Aktualny prototyp dungeonu i bossa wielofazowego; pomarańczowy telegraph komunikuje obszar ataku.")
    doc.add_heading("Bossowie i obozy", level=2)
    p(doc, "Boss terenowy pozostaje w ograniczonym obszarze — na szczycie, w dolinie, przy jeziorze lawy, ruinach lub arenie — zamiast wędrować przez całą krainę. Boss dungeonu kończy wnętrze. Dzikie obozowiska mogą być celem questa, źródłem skrzyni albo siedzibą patrolu. Regionalny finał łączy bossów i cele w zależności od szablonu, po czym kieruje gracza ku następnej krainie.")

    section_title(doc, "19", "HUD, menu, mapa i informacja zwrotna", "Interfejs ma być lekki i charakterystyczny, ale jednocześnie pokazywać głębię statystyk bez przeładowania ekranu.")
    doc.add_heading("HUD w świecie", level=2)
    bullets(doc, [
        "Dolna część ekranu: zdrowie, zasób klasy, stamina ruchowa i pressure combo, gdy jest aktywne.",
        "Osiem przypisywalnych zdolności z kosztem i czytelnym cooldownem.",
        "Nazwa i obrys przeciwnika pokazują kolor zagrożenia, nie numer poziomu.",
        "Krótki region banner przy wejściu; nie zabiera sterowania.",
        "Czytelne komunikaty Legendary/Mystic widoczne dla całej grupy.",
        "Telegraphy bossów pozostają widoczne na kolorowym terenie i w mgle.",
    ])
    doc.add_heading("Menu główne", level=2)
    p(doc, "Wersja 0.38 uruchamia się w autorskim angielskim menu z lekkim voxelowym krajobrazem. Continue rozpoznaje zapis, New Journey rozpoczyna nową podróż, Co-op przechodzi do Host / Join by IP, a Testing Grounds i Playground pozostają dostępnymi wejściami dla produkcji. Settings zapisuje głośność, tryb okna oraz VSync bez ładowania świata.")
    add_image(doc, SHOTS / "0.38" / "mythbounds_main_menu_038.png",
              "Main Menu 0.38 — wejście do podróży, co-opu, ustawień i środowisk testowych na lekkim tle voxelowym.")
    doc.add_heading("Menu Adventure Journal", level=2)
    table(doc, ["Zakładka", "Zawartość"], [
        ("Character", "Poziom, statystyki podstawowe i dodatkowe, rasa, klasa, spec."),
        ("Equipment", "Sloty, porównanie, wygląd i tooltip efektów."),
        ("Talents", "Małe drzewka klasy, specjalizacji i przygody."),
        ("Professions", "Poziom 1–100, receptury, kolejne odblokowania i stacje."),
        ("Weapon Skills", "Biegłość 1–300 dla rodzin broni."),
        ("Defense", "Postęp, premie i źródła prawidłowego treningu."),
        ("Quest Journal", "Regionalne rozdziały, łańcuchy i zakończone zadania."),
        ("Map", "Pełna mapa pod M, odkryte punkty i teren."),
    ], [1.55, 4.8], 8.5)
    doc.add_heading("Minimapa 3D", level=2)
    p(doc, "Minimapa pokazuje ukształtowanie terenu, duże sylwetki i odkryte miejsca. Nie odsłania z góry wszystkich studni, kapliczek, dungeonów i obozów. Pełna mapa pod M służy planowaniu trasy i porównaniu krain, ale zachowuje mgłę odkrywania.")

    section_title(doc, "20", "CubeForge — własne centrum tworzenia zawartości", "CubeForge jest samodzielnym programem Windows, który zamienia asset i dane projektu w paczkę gotową do użycia w Mythbounds.")
    doc.add_heading("Modeler voxelowy", level=2)
    bullets(doc, [
        "Większe siatki i wysokość dla szczegółowych postaci, drzew, skał, chmur, budynków, broni i dekoracji.",
        "Intuicyjny edytor istniejących warstw; scroll przełącza tylko warstwy, nie tworzy nowych.",
        "Rysowanie jednego voxela, całej ściany, bryły, kwadratu, koła i innych kształtów.",
        "Obracany podgląd 3D, malowanie wybraną barwą bezpośrednio na voxelu i zastępowanie koloru.",
        "Greedy merge łączy sąsiadujące voxele tego samego koloru w większą geometrię eksportową.",
        "Kategorie rozszerzalne przez użytkownika, na przykład drzewo, chmura, skała, broń, pancerz, mikstura, materiał lub zwykły przedmiot.",
    ])
    doc.add_heading("Edytor budynków i modułów", level=2)
    table(doc, ["Kategoria", "Zastosowanie"], [
        ("Building", "Kompletny dom, kuźnia, karczma, kapliczka albo wejście do dungeonu."),
        ("Wall / Roof / Floor", "Moduły konstrukcyjne ze wspólną skalą i socketami krawędzi."),
        ("Door / Window", "Czytelne otwory, doorway collision i zgodność z postacią oraz AI."),
        ("Furniture / Lamp", "Wyposażenie wnętrz; lampa oznacza emisję i limitowane światło runtime."),
        ("Road", "Nawierzchnia, szare obrzeża, mostek lub część przełęczy."),
    ], [1.75, 4.6])
    p(doc, "Profil 64×64×96 oraz presety domu, ściany, dachu, drzwi, okna i lampy przyspieszają start. Publikacja tworzy rekord building_assets z footprintem, wysokością, kolizją, światłem i socket_tags. Automatyczne składanie wiosek oraz dungeonów z socketów jest osobnym krokiem runtime, nie funkcją deklarowaną jako gotowa.")
    doc.add_heading("Publikacja modelu i przedmiotu", level=2)
    p(doc, "Gotowy model otrzymuje ID, nazwę, kategorię, skalę, pivot, sockety, wariant kolizji i budżet wydajności. Może zostać przypisany jako broń, przedmiot, roślina, drzewo, pancerz, składnik lub obiekt świata. Eksport obejmuje dane źródłowe, zoptymalizowany model oraz wpis katalogowy używany przez grę.")
    doc.add_heading("Kreator broni", level=2)
    bullets(doc, [
        "Nazwa, opis, ikona importowana lub autorender 256×256 z przezroczystością.",
        "Rodzina broni, pivot, ręka główna/off-hand, typ obrażeń i anim set.",
        "Statystyki, wymagania klasy, rarity, źródła dropu i wartość handlowa.",
        "Efekty on_hit/on_crit/on_block/on_dodge/on_kill/low_health lub aura Mystic.",
        "Eksport do walidowanych danych gry bez ręcznego kopiowania plików między folderami.",
    ])
    doc.add_heading("Animation Studio", level=2)
    p(doc, "Centrum animacji obsługuje postacie, drzewa i inne obiekty. Biblioteka obejmuje idle, walk/run, sprint, jump, dodge/roll, attack, block/parry, cast, hit, downed, death i interakcje. Animacje korzystają z nazwanych socketów oraz wspólnego kontraktu, aby nowe modele mogły wejść do gry bez przebudowy kontrolera.")
    doc.add_heading("Walidacja i dokumentacja", level=2)
    p(doc, "CubeForge generuje raport brakujących pól, nieprawidłowych ID, zbyt ciężkich modeli, konfliktów receptur, zerwanych quest chainów i brakujących ikon. Każda publikacja assetu aktualizuje manifest, katalog danych i ślad pochodzenia. Dzięki temu przyszłe AI lub członek zespołu może znaleźć źródło, format i przeznaczenie assetu.")

    section_title(doc, "21", "Co-op, zapis i architektura techniczna", "Docelowa sesja obsługuje od 2 do 8 graczy; stabilizacja przebiega etapami 2 → 4 → 8.")
    doc.add_heading("Docelowy model 1–8", level=2)
    p(doc, "Mythbounds działa w single playerze oraz jako hostowana sesja co-op dla maksymalnie 8 osób: jeden host i do siedmiu gości. Limit dwuosobowy dotyczy wyłącznie pierwszego prototypu sieciowego 0.36 i nie jest limitem projektu. Host pozostaje właścicielem świata, a profile postaci gości zachowują ich indywidualną progresję.")
    bullets(doc, [
        "Lobby udostępnia 8 slotów, zaproszenia/adres hosta, stan gotowości oraz kontrolę prywatności sesji.",
        "Interest management wysyła klientowi tylko encje, zdarzenia i chunki w jego obszarze zainteresowania; gracze mogą rozdzielić się w krainie bez replikowania całego świata każdemu.",
        "Regionalne questy i ważne odkrycia są współdzielone według reguł party, ale osobista postać, wyposażenie, profesje i biegłości pozostają per gracz.",
        "Spotkanie skaluje się według liczby aktywnych uczestników zablokowanej przy rozpoczęciu lub fazie bossa, nie według liczby osób AFK w lobby.",
        "Skalowanie dodaje role, przeciwników i mechaniki, a dopiero potem umiarkowanie zwiększa HP; ośmiu graczy nie powinno walczyć wyłącznie z gąbką obrażeń.",
        "Skrzynia bossa tworzy maksymalnie 8 niezależnych personal_loot_claim, po jednym dla każdego uprawnionego uczestnika.",
    ])
    doc.add_heading("Stan prototypu 0.36", level=2)
    add_image(doc, SHOTS / "0.36" / "mythbounds_coop_lobby_036.png",
              "Co-op Alpha 0.36 — host, gość i połączenie bezpośrednie po IP, LAN lub Hamachi/VPN.")
    table(doc, ["Działa", "Świadome ograniczenie"], [
        ("Host + 1 gość przez ENet/UDP 7777.", "To wyłącznie limit techniczny alpha 0.36; docelowo host + 7 gości."),
        ("LAN, Hamachi/VPN lub publiczne IPv4.", "Publiczne IP może wymagać przekierowania portu i zapory."),
        ("Pozycja, obrót, obecność i nazwa ~20 Hz.", "Przeciwnicy, czas i loot nie są jeszcze replikowane."),
        ("Walidacja częstotliwości, liczb, granic i skoków ruchu.", "Nie jest to jeszcze pełna wspólna kampania."),
        ("Identyczny deterministyczny seed.", "Host jest właścicielem świata i zapisu."),
    ], [3.15, 3.2], 8.3)
    doc.add_heading("Model autorytetu", level=2)
    bullets(doc, [
        "Klient wysyła żądanie akcji, kierunek i numer sekwencji; nie wysyła gotowych obrażeń, złota, XP ani przedmiotu.",
        "Host sprawdza cooldown, zasięg, zasób, cel, wkład w spotkanie i regułę lootu.",
        "Przeciwnicy otrzymują stabilne network_entity_id, a host prowadzi ich AI, HP, śmierć i respawn.",
        "Zapis dzieli się na host world save oraz guest character profile, z migracją wersji i testem reconnect.",
        "Stan nie jest kopiowany w całości co klatkę; system używa snapshotów, zdarzeń i deterministycznej bazy świata.",
    ])
    doc.add_heading("Wymagania sprzętowe i rendering", level=2)
    p(doc, "Projekt korzysta z Godot 4, GDScript i renderera Compatibility. Docelowym dolnym punktem odniesienia klienta jest Intel UHD 620 przy 1366×768 i co najmniej 30 FPS podczas normalnej rozgrywki. Teren jest streamowany wokół graczy, horyzont ukrywa mgła, a modele wykorzystują łączenie voxeli, MultiMesh i budżety per asset. Obecny prototyp osiągał około 58–60 FPS w wybranych testach GPU. Pełny region wymaga osobnych benchmarków dla klienta oraz hosta przy 2, 4 i 8 graczach; przy ośmiu osobach host może wymagać mocniejszego CPU i stabilniejszego łącza niż minimalny klient graficzny.")

    section_title(doc, "22", "Stan realizacji", "Projekt ma działający fundament, lecz pełna wizja wymaga konsekwentnej produkcji systemów i zawartości.")
    table(doc, ["Obszar", "Status", "Dowód / zakres"], [
        ("CubeForge", "WDROŻONE / PROTOTYP", "Modeler, podgląd 3D, kategorie, dane postaci, przedmiotów, receptur, questów i publikacja assetów."),
        ("Postać i ruch", "WDROŻONE", "Ruch, sprint, skok, automatyczny krok, unik i kamera trzecioosobowa."),
        ("Main Menu", "WDROŻONE", "0.38: Continue/New Journey/Co-op/Testing Grounds/Playground/Settings/Quit oraz trwałe ustawienia audio i obrazu."),
        ("Warrior / Weapon Master", "WDROŻONE", "Trafiony LMB buduje Rage, RMB wydaje 25–100, cztery aktywne sloty i osobna stamina ruchu; pełne drzewko pozostaje do wdrożenia."),
        ("Shaman", "WDROŻONE", "0.39: trafiony LMB buduje Spirit, RMB wydaje 25–100, obie specjalizacje mają po 6 grywalnych zdolności, 4 aktywne sloty, ograniczone totemy i reakcje żywiołów."),
        ("Acolyte", "ZATWIERDZONE", "Pełny koncept Priest/Cult Priest w tym Fountain of Dawn i macki."),
        ("Wioska i usługi", "PROTOTYP", "First Hearth, merchant, recipe merchant, blacksmith i NPC questowi."),
        ("Quest chain", "PROTOTYP", "Łańcuch First Hearth i narzędzie do łączenia questów/NPC."),
        ("Profesje/crafting", "PROTOTYP", "6 profesji, widok postępu, znane receptury i stacje."),
        ("Obóz/czas", "PROTOTYP", "Camp menu, odpoczynek, noc i spotkania przerywające."),
        ("Dungeon/boss", "PROTOTYP", "Pierwsza przestrzeń, boss wielofazowy, telegraph i loot loop."),
        ("Co-op", "ALPHA", "0.36: host + 1 gość, obecność i ruch. Cel produktu: host + 7 gości; walka, loot, questy, zapis i skalowanie 2 → 4 → 8 są kolejnymi krokami."),
        ("Regiony/biomy", "CZĘŚCIOWO", "Streaming, mgła i atmosfera istnieją; pełny generator 3 biomów i finałów pozostaje do produkcji."),
        ("Legendary/Mystic", "ZATWIERDZONE", "Zasady rarity, ogłoszeń, ownership, personal loot i handlu."),
        ("Downed/death", "ZATWIERDZONE", "Pełny przepływ stanów, podnoszenia, resurrection i kapliczek."),
        ("Mapa 3D", "ZATWIERDZONE", "Wymaga wdrożenia po pełnym regionie."),
    ], [1.35, 1.25, 3.75], 8.0)
    callout(doc, "Najważniejsza granica", "Obecna wersja umożliwia wspólną obecność i eksplorację, lecz nie powinna być prezentowana jako ukończony co-op RPG. Najpierw trzeba zsynchronizować czas, wrogów, walkę, loot, interakcje, questy i zapis.", PALE_GOLD, GOLD)

    section_title(doc, "23", "Plan produkcji", "Każdy etap kończy się grywalnym rezultatem i mierzalnym kryterium, nie tylko listą kodu.")
    table(doc, ["Faza", "Zakres", "Kryterium wyjścia"], [
        ("A — Stabilny co-op", "Najpierw 2 PC, następnie 4 i 8 klientów: telemetria, czas, wrogowie, ataki, loot, interakcje, crafting, questy i reconnect.", "30 min przy 8 graczach bez desynchronizacji i bez duplikacji zapisu/lootu."),
        ("B — Walka i progresja", "Threat colors, pressure combo, Defense, 4 sloty aktywne, drzewka, pełne wyposażenie.", "Dwie klasy kończą pełną pętlę walki i rozwoju w single/co-op."),
        ("C — Pierwsza kraina", "Verdant Forest, wioska, camp, miniboss, dungeon, waystone, śmierć, finał, minimapa.", "30–45 min kompletnej przygody solo i w grupie 2–8, zapis i powrót."),
        ("D — Trzy biomy", "Gloamwood, Ashen Caldera, lawa, zasoby, patrole, moduły dungeonów i duży region.", "Każdy biom ma własną mechanikę, muzykę, populację i finał."),
        ("E — Zawartość", "Pozostałe klasy/rasy, łódź, lotnia, gemy, biomy 4–10 i warianty dungeonów.", "Rozszerzanie bez naruszenia wydajności i autorytetu hosta."),
    ], [1.15, 3.15, 2.05], 7.9)
    doc.add_heading("Definition of Done: pierwsza pełna kraina", level=2)
    numbered(doc, [
        "Drużyna 1–8 graczy wchodzi do Verdant Forest bez widocznego przycięcia streamingu.",
        "Znajdują wioskę, aktywują waystone i przyjmują regionalny quest.",
        "Zbierają zasoby i zwiększają co najmniej jedną profesję oraz jedną biegłość.",
        "Stawiają obóz i przesypiają część nocy.",
        "Rozpoznają przyjazny albo wrogi patrol.",
        "Pokonują obozowisko lub minibossa.",
        "Kończą dungeon i każdy odbiera personal loot z bossa.",
        "Testują Downed, wskrzeszenie lub respawn bez utraty poziomu.",
        "Otrzymują prowadzenie do następnej krainy.",
        "Stan zachowuje się po zapisie, rozłączeniu i ponownym dołączeniu.",
        "Gra utrzymuje co najmniej 30 FPS na Intel UHD 620.",
    ])

    section_title(doc, "24", "Potrzeba finansowania i potencjał współpracy", "Sponsor może przyspieszyć przejście od szerokiego prototypu do dopracowanego pionowego wycinka gotowego do publicznych testów.")
    doc.add_heading("Najlepsze wykorzystanie środków", level=2)
    table(doc, ["Obszar", "Rezultat"], [
        ("Voxel art i animacja", "Spójny Purrian, modularne wyposażenie, pierwsze potwory, NPC, dungeon i czytelne VFX."),
        ("UI/UX", "Oryginalny HUD, mapa 3D, ekrany wyposażenia, talentów, profesji i co-opu."),
        ("Audio", "Motyw Verdant Forest, warstwy walki/wioski/nocy oraz podstawowy sound design."),
        ("Networking i QA", "Testy 2 → 4 → 8 klientów, reconnect, interest management, autorytet hosta, antyduplikacja lootu i profile graczy."),
        ("Content design", "Pierwsza pełna kraina, modułowy dungeon, quest regionalny i boss z personal loot."),
        ("Optymalizacja", "Budżety assetów, streaming, mgła, batching i testy na Intel UHD 620."),
    ], [2.0, 4.35])
    doc.add_heading("Proponowany milestone sponsorki", level=2)
    callout(doc, "Vertical slice", "Jedna kompletna kraina Verdant Forest dla 1–8 graczy: wioska i usługi, regionalny quest, profesje i crafting, obóz i noc, patrol, miniboss, proceduralny dungeon, skalowane spotkania, boss, personal loot, Downed/respawn, zapis/reconnect oraz stabilne działanie testowane kolejno przy 2, 4 i 8 osobach.", PALE_BLUE, BLUE)
    p(doc, "Taki wycinek pokazuje cały model gry w małej skali i umożliwia wiarygodne rozmowy z wydawcą, społecznością lub kolejnym partnerem. Nie wymaga jednoczesnego finansowania 10–20 biomów; najpierw potwierdza jakość pętli, współpracy i pipeline'u CubeForge.")
    doc.add_heading("Co już obniża ryzyko", level=2)
    bullets(doc, [
        "Działający projekt Godot, a nie wyłącznie prezentacja koncepcyjna.",
        "Własny edytor CubeForge i struktury danych ograniczające ręczne przepisywanie zawartości.",
        "Regularne testy funkcjonalne, smoke, soak i benchmarki na realnym słabym GPU.",
        "Udowodnione połączenie host–guest i jasno opisany porządek rozszerzania autorytetu.",
        "Dokumentacja oraz pliki handoff dla przyszłych programistów i narzędzi AI.",
    ])

    section_title(doc, "25", "Ryzyka i zabezpieczenia", "Największym zagrożeniem nie jest brak pomysłów, lecz rozproszenie produkcji. Plan celowo wymusza kolejność.")
    table(doc, ["Ryzyko", "Zabezpieczenie"], [
        ("Zbyt szeroki zakres", "Pionowy wycinek jednej krainy; nowe klasy i biomy dopiero po stabilizacji fundamentu."),
        ("Zależność od inspiracji", "Autorskie nazwy, sylwetki, UI, muzyka, fabuła, modele i zasady; inspiracja dotyczy odczuć."),
        ("Proceduralna monotonność", "Każdy biom wymaga własnej populacji, zasobów, modułów dungeonów, atmosfery i regionalnego zwrotu."),
        ("Desynchronizacja co-op", "Host authoritative, atomowe transakcje, stabilne ID, reconnect i testy dwóch procesów/komputerów."),
        ("Duplikacja lub utrata lootu", "Jednorazowe pickup ID, personal_loot_claim zapisany przed pokazaniem wyniku."),
        ("Problemy wydajności", "Compatibility renderer, budżet voxeli, greedy merge, MultiMesh, streaming i test UHD 620."),
        ("Nadmiar ręcznej pracy", "CubeForge, modułowe postacie, katalog assetów, walidatory questów/receptur i eksport danych."),
        ("Power creep", "Małe drzewka, limity Defense/weapon skill, rarity budgets, reakcje bez obowiązkowej jednej kombinacji."),
    ], [2.1, 4.25], 8.2)

    section_title(doc, "26", "Metryki jakości i plan testów", "Sukces jest mierzony doświadczeniem gracza, stabilnością zapisu i płynnością, nie liczbą dodanych systemów.")
    table(doc, ["Obszar", "Metryka / test"], [
        ("Wydajność", "Minimum 30 FPS klienta na Intel UHD 620, 1366×768; osobny stress test hosta przy 2, 4 i 8 graczach."),
        ("Co-op", "30 min przy 8 graczach bez rozłączenia; ping/jitter/loss w logu; brak desync pozycji, czasu i encounter scaling."),
        ("Zapis", "Zapis/odczyt po queście, loocie, craftingu, śmierci, reconnect i migracji wersji."),
        ("Loot", "Dwa równoczesne pickupy nie duplikują przedmiotu; każdy uprawniony gracz ma dokładnie jeden boss claim."),
        ("Dungeon", "100% seedów testowych ma ścieżkę wejście–boss–wyjście i żadnych odciętych celów obowiązkowych."),
        ("Balans", "Zielony/żółty czytelny solo; pomarańczowy osiągalny przez skill/build; czerwony nie staje się trywialny przez exploit combo."),
        ("UX", "Gracz bez instrukcji odnajduje wioskę, equip, profesje, quest journal i obóz w pierwszej sesji."),
        ("Pipeline", "Nowe drzewo, broń lub quest przechodzi CubeForge → walidacja → gra bez ręcznego kopiowania losowych plików."),
    ], [1.7, 4.65], 8.3)
    doc.add_heading("Obowiązkowe poziomy testów", level=2)
    bullets(doc, [
        "Testy jednostkowe kontrolerów klas, generatorów, receptur, questów i zapisów.",
        "Headless integration dla świata, AI, walki, death flow i host-authoritative żądań.",
        "Dwuprocesowy loopback host/client oraz test niezgodnej wersji protokołu.",
        "Ręczny test LAN/Hamachi najpierw na 2 fizycznych komputerach, następnie test 4 i 8 klientów fizycznych lub kontrolowanych instancji testowych.",
        "Smoke każdej zakładki i kreatora CubeForge: otwarcie, edycja, zapis, ponowne otwarcie, eksport i łączenie danych.",
        "Render/benchmark na właściwym GPU po każdej dużej zmianie terenu, roślinności, postaci lub VFX.",
    ])

    section_title(doc, "A", "Załącznik: skrócony schemat danych", "Wspólne ID i walidacja pozwalają łączyć CubeForge, Godot, zapis oraz przyszłe narzędzia AI.")
    table(doc, ["Rekord", "Kluczowe pola"], [
        ("Race", "id, display_name, passive_id, body_types, face_assets, hair_assets, palette_rules"),
        ("Class/Spec", "id, resource, stat_weights, weapon_families, tree_id, ability_pool"),
        ("Ability", "id, cost, cooldown, range, tags, scaling, telegraph, animation, vfx"),
        ("Item", "id/seed, base_id, rarity, stats, affixes, unique_effect, owner, trade_rule"),
        ("Recipe", "id, profession_id, required_skill, ingredients, station, result"),
        ("Quest", "id, giver_id, objectives, rewards, turn_in_id, next_quest_ids"),
        ("Region", "seed, generator_version, biome, budget, villages, dungeons, boss, quest_chapter"),
        ("Network entity", "network_entity_id, owner/authority, snapshot, sequence, persistence flags"),
    ], [1.55, 4.8], 8.3)

    section_title(doc, "B", "Załącznik: słownik", "Najważniejsze terminy używane w dokumentacji i produkcji.")
    table(doc, ["Termin", "Znaczenie"], [
        ("Kraina / region", "Duża jednostka świata z biomem, wioską, dungeonem, bossem i rozdziałem zadań."),
        ("Chunk", "Streamowany fragment terenu."),
        ("POI", "Point of Interest: wioska, studnia, ruina, kapliczka, obóz, dungeon lub arena."),
        ("Pressure combo", "Ciąg poprawnych akcji przełamujący część odporności trudnego celu."),
        ("Downed", "Stan powalenia przed pełną śmiercią; możliwe czołganie i podniesienie."),
        ("Dead", "Stan po bleedout; wymaga resurrection lub respawnu."),
        ("Personal loot claim", "Jednorazowe prawo konkretnego gracza do nagrody ze skrzyni spotkania."),
        ("Host authoritative", "Host rozstrzyga prawdziwy stan walki, świata, lootu i zapisu."),
        ("Vertical slice", "Jedna kompletna kraina pokazująca pełną pętlę i jakość docelową."),
        ("CubeForge", "Samodzielny zestaw narzędzi do modeli, animacji, przedmiotów, receptur, questów i eksportu."),
    ], [1.75, 4.6], 8.5)

    section_title(doc, "C", "Załącznik: decyzje zamrożone dla pionowego wycinka", "Te zasady nie powinny zmieniać się bez testu i aktualizacji całej dokumentacji.")
    numbered(doc, [
        "Gra nazywa się Mythbounds; pakiet narzędzi nazywa się CubeForge.",
        "Runtime gry jest po angielsku.",
        "Docelowy co-op to host + maksymalnie 7 gości przez ENet/UDP 7777; alpha 0.36 obsługuje tylko host + 1 gościa.",
        "Wioski łączą się drogami; dzikie POI nie są automatycznie do nich podłączane.",
        "Standardowy region ma 1 wioskę; duży może mieć 2 przy zachowaniu minimalnej odległości.",
        "Każda klasa może działać solo i ma 2 specjalizacje.",
        "Gracz zaczyna z 1 punktem i bez nauczonych aktywnych zdolności.",
        "Pasek ma 4 sloty aktywne, a akcje podróżne pozostają poza nim.",
        "Zwykły loot jest wspólny; boss ma personal loot claim dla każdego uprawnionego gracza.",
        "Legendary jest złote i zwykle proceduralne; Mystic jest czerwone i zawsze ręcznie zaprojektowane.",
        "Każda klasa może ręcznie podnieść Downed; resurrection Dead wymaga talentu Shamana lub Priesta.",
        "Drzew nie ścinamy, terenu swobodnie nie kopiemy, a eksplozje dotyczą wyłącznie autorskich blokad.",
        "Pierwsze trzy biomy to Verdant Forest, Gloamwood i Ashen Caldera.",
        "Minimalny cel wydajności to 30 FPS na Intel UHD 620.",
    ])
    callout(doc, "Następna aktualizacja GDD", "Wszystkie 12 zestawów zdolności ma zatwierdzony kontrakt. Następne aktualizacje powinny dopisywać wyniki pionowych implementacji, testy balansu i koszt produkcji VFX, bez przedstawiania projektu danych jako gotowego runtime.", PALE_GOLD, GOLD)

    # Document properties and final cleanup.
    doc.core_properties.title = "Mythbounds — Game Design Document"
    doc.core_properties.subject = "Pełna wizja gry, mechaniki, stan prototypu i plan produkcji"
    doc.core_properties.author = "Mythbounds Project"
    doc.core_properties.keywords = "Mythbounds, CubeForge, GDD, voxel RPG, co-op, Godot"
    doc.core_properties.comments = "Sponsor-ready GDD 1.1 — docelowy co-op 1–8"

    settings = doc.settings.element
    update_fields = settings.find(qn("w:updateFields"))
    if update_fields is None:
        update_fields = OxmlElement("w:updateFields")
        settings.append(update_fields)
    update_fields.set(qn("w:val"), "true")

    # Ensure all tables avoid splitting rows where practical.
    for tbl in doc.tables:
        normalize_table_geometry(tbl)
        set_repeat_table_header(tbl.rows[0])
        for row in tbl.rows:
            tr_pr = row._tr.get_or_add_trPr()
            cant_split = OxmlElement("w:cantSplit")
            tr_pr.append(cant_split)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    build()
