"""Build the PlugAndPlay_Quote_Template document-generation template.

The template is deliberately a *mock*: every figure is baked into the .docx, so
the generated proposal always renders quote 00000020 (the AI CoE demo quote with
the approved 15% discount on Ecosystem) no matter which record it runs against.
That removes the ODT/token chain from the demo path -- nothing can come out blank.

Branding reuses the palette and imagery already shipped for the catalog: the
logo and the five product tiles under unpackaged/post_pnp_ux/staticresources/
are embedded straight into the document instead of going through IMG_ tokens.

The script owns one artifact:
  * unpackaged/post_docgen/documentTemplates/PlugAndPlay_Quote_Template_1.dt

Usage:
    python scripts/pnp/generate_pnp_quote_template.py [--output PATH]
"""

from __future__ import annotations

import argparse
import tempfile
from pathlib import Path

from docx import Document
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor
from PIL import Image, ImageDraw, ImageFont

# Palette sampled from the Plug & Play logo, same values as generate_product_images.py
CYAN = (2, 244, 228)
TEAL = (23, 208, 218)
BLUE = (48, 162, 205)
NAVY = (29, 42, 87)
NAVY_DEEP = (14, 21, 62)
WHITE = (255, 255, 255)

HEX_CYAN = "02F4E4"
HEX_BLUE = "30A2CD"
HEX_NAVY = "1D2A57"
HEX_NAVY_DEEP = "0E153E"
HEX_WHITE = "FFFFFF"
HEX_MIST = "F4F7FB"  # very light navy tint for card/zebra fills
HEX_LINE = "DCE3ED"  # hairline separators
HEX_GREY = "5A6781"  # secondary text

FONT_FILE = "/System/Library/Fonts/HelveticaNeue.ttc"
FONT_BOLD = 1
FONT_BLACK_CONDENSED = 9
FONT_MEDIUM = 10

# Word text uses a font that also exists on the Microsoft 365 conversion service.
DOC_FONT = "Arial"

STATIC_RESOURCES = Path("unpackaged/post_pnp_ux/staticresources")
DEFAULT_OUTPUT = Path(
    "unpackaged/post_docgen/documentTemplates/PlugAndPlay_Quote_Template_1.dt"
)

PAGE_WIDTH_CM = 21.0  # A4; python-docx defaults to Letter, which is 1.8cm shorter
PAGE_HEIGHT_CM = 29.7
MARGIN_CM = 1.7
CONTENT_CM = PAGE_WIDTH_CM - 2 * MARGIN_CM  # 17.6

# --- The mocked quote -------------------------------------------------------
QUOTE = {
    "name": "Presupuesto AI CoE 2026",
    "number": "00000020",
    "account": "S4G",
    "opportunity": "S4G - AI CoE",
    "valid_from": "16/07/2026",
    "valid_to": "15/07/2027",
    "currency": "USD",
    "subtotal": "USD 340.000,00",
    "discount_pct": "8,82%",
    "discount_amount": "-USD 30.000,00",
    "grand_total": "USD 310.000,00",
    "approved_on": "14/09/2026",
}

# (resource, name, sku, blurb, is_child, qty, list price, discount, net)
LINES = [
    (
        "PnP_ECOSYSTEM",
        "Ecosystem",
        "PNP-ECOSYSTEM",
        "Bundle configurable de servicios de innovación, complementarios, "
        "formativos y de marketing.",
        False,
        "1",
        "USD 200.000,00",
        "15,00%",
        "USD 170.000,00",
    ),
    (
        "PnP_SVC_RESEARCH",
        "General Market Research & Industry Analysis",
        "PNP-SVC-RESEARCH",
        "Informe de investigación de mercado y análisis sectorial.",
        True,
        "1",
        "USD 50.000,00",
        "-",
        "USD 50.000,00",
    ),
    (
        "PnP_SVC_EXPO",
        "Expo",
        "PNP-SVC-EXPO",
        "Evento de showcase y expo de startups.",
        True,
        "1",
        "USD 40.000,00",
        "-",
        "USD 40.000,00",
    ),
    (
        "PnP_SVC_PLAYBOOK",
        "Playbook Access",
        "PNP-SVC-PLAYBOOK",
        "Acceso al playbook de innovación de Plug and Play.",
        True,
        "1",
        "USD 30.000,00",
        "-",
        "USD 30.000,00",
    ),
    (
        "PnP_SVC_EVTDESIGN",
        "Event Design & Branding Materials",
        "PNP-SVC-EVTDESIGN",
        "Diseño de evento y materiales de marca.",
        True,
        "1",
        "USD 20.000,00",
        "-",
        "USD 20.000,00",
    ),
]

TERMS = [
    (
        "Vigencia de la oferta",
        "Los precios indicados se mantienen hasta el 15/10/2026. Pasada esa fecha "
        "la propuesta deberá revisarse con el equipo comercial.",
    ),
    (
        "Periodo de servicio",
        f"Del {QUOTE['valid_from']} al {QUOTE['valid_to']}, renovable por periodos "
        "anuales salvo preaviso de 60 días.",
    ),
    (
        "Facturación",
        "Anual por adelantado a la firma. Pago a 30 días desde la fecha de factura. "
        f"Importes expresados en {QUOTE['currency']}, impuestos no incluidos.",
    ),
    (
        "Descuentos",
        f"El descuento del 15,00% aplicado sobre Ecosystem fue aprobado el "
        f"{QUOTE['approved_on']} conforme a la política de aprobaciones comerciales. "
        "Es exclusivo de esta propuesta y no se aplica a renovaciones.",
    ),
    (
        "Confidencialidad",
        "Documento confidencial dirigido únicamente al destinatario. Queda prohibida "
        "su reproducción o distribución sin autorización escrita de Plug and Play.",
    ),
]


# --- PIL: branded hero banner ----------------------------------------------
def font(index: int, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_FILE, size, index=index)


def _lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def build_hero(path: Path) -> None:
    """Navy banner with the logo, the wordmark and the document title."""
    ss = 2
    w, h = 2100 * ss, 470 * ss
    img = Image.new("RGB", (w, h), NAVY_DEEP)
    d = ImageDraw.Draw(img, "RGBA")

    # Diagonal navy gradient, lighter towards the right edge.
    for x in range(0, w, 4):
        d.rectangle([x, 0, x + 4, h], fill=_lerp(NAVY_DEEP, NAVY, x / w))

    # Soft geometric accents on the right third.
    d.ellipse([w - 560 * ss, -210 * ss, w + 180 * ss, 420 * ss], fill=(48, 162, 205, 46))
    d.ellipse([w - 360 * ss, 100 * ss, w + 260 * ss, 620 * ss], fill=(2, 244, 228, 30))
    for i in range(9):
        x = w - (520 - i * 46) * ss
        d.line([(x, h), (x + 126 * ss, 0)], fill=(2, 244, 228, 26), width=3 * ss)

    # Cyan keyline along the bottom edge.
    d.rectangle([0, h - 11 * ss, w, h], fill=CYAN)

    # Logo mark, composited so its transparency reads against the navy.
    logo = Image.open(STATIC_RESOURCES / "PnP_Logo.png").convert("RGBA")
    side = 118 * ss
    logo = logo.resize((side, side), Image.LANCZOS)
    img.paste(logo, (128 * ss, 56 * ss), logo)

    d.text(
        (268 * ss, 74 * ss),
        "PLUGANDPLAY",
        font=font(FONT_BLACK_CONDENSED, 70 * ss),
        fill=WHITE,
    )
    d.text(
        (272 * ss, 144 * ss),
        "CORPORATE INNOVATION PLATFORM",
        font=font(FONT_MEDIUM, 25 * ss),
        fill=CYAN,
    )

    d.text(
        (128 * ss, 254 * ss),
        "PROPUESTA COMERCIAL",
        font=font(FONT_BOLD, 58 * ss),
        fill=WHITE,
    )
    d.rectangle([128 * ss, 340 * ss, 372 * ss, 348 * ss], fill=CYAN)
    d.text(
        (128 * ss, 370 * ss),
        f"Presupuesto {QUOTE['number']}  |  {QUOTE['valid_from']}",
        font=font(FONT_MEDIUM, 28 * ss),
        fill=(205, 216, 235),
    )

    img.resize((w // ss, h // ss), Image.LANCZOS).save(path, "PNG")


def build_footer_mark(path: Path) -> None:
    """Small logo lockup used in the page footer."""
    ss = 2
    w, h = 560 * ss, 96 * ss
    img = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    d = ImageDraw.Draw(img, "RGBA")

    logo = Image.open(STATIC_RESOURCES / "PnP_Logo.png").convert("RGBA")
    side = 72 * ss
    logo = logo.resize((side, side), Image.LANCZOS)
    img.paste(logo, (0, 12 * ss), logo)

    d.text((92 * ss, 30 * ss), "PLUGANDPLAY", font=font(FONT_BLACK_CONDENSED, 44 * ss), fill=NAVY)
    img.resize((w // ss, h // ss), Image.LANCZOS).save(path, "PNG")


# --- python-docx helpers ----------------------------------------------------
def shade(cell, fill: str) -> None:
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    cell._tc.get_or_add_tcPr().append(shd)


def cell_margins(cell, top=60, bottom=60, left=110, right=110) -> None:
    """Padding in twentieths of a point."""
    mar = OxmlElement("w:tcMar")
    for edge, value in (("top", top), ("left", left), ("bottom", bottom), ("right", right)):
        node = OxmlElement(f"w:{edge}")
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")
        mar.append(node)
    cell._tc.get_or_add_tcPr().append(mar)


def clear_table_borders(table) -> None:
    borders = OxmlElement("w:tblBorders")
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        node = OxmlElement(f"w:{edge}")
        node.set(qn("w:val"), "none")
        node.set(qn("w:sz"), "0")
        borders.append(node)
    table._tbl.tblPr.append(borders)


def cell_border(cell, edge: str, color: str, size: int = 6) -> None:
    tcPr = cell._tc.get_or_add_tcPr()
    borders = tcPr.find(qn("w:tcBorders"))
    if borders is None:
        borders = OxmlElement("w:tcBorders")
        tcPr.append(borders)
    node = OxmlElement(f"w:{edge}")
    node.set(qn("w:val"), "single")
    node.set(qn("w:sz"), str(size))
    node.set(qn("w:space"), "0")
    node.set(qn("w:color"), color)
    borders.append(node)


def fix_widths(table, widths_cm) -> None:
    """Word only honours column widths when they are set on every cell."""
    layout = OxmlElement("w:tblLayout")
    layout.set(qn("w:type"), "fixed")
    table._tbl.tblPr.append(layout)
    table.autofit = False
    for row in table.rows:
        for cell, width in zip(row.cells, widths_cm):
            cell.width = Cm(width)


def write(cell_or_par, text: str, *, size=9.5, bold=False, color=HEX_NAVY,
          align=WD_ALIGN_PARAGRAPH.LEFT, space_after=0, space_before=0,
          italic=False, caps=False):
    par = cell_or_par.paragraphs[0] if hasattr(cell_or_par, "paragraphs") else cell_or_par
    if par.runs:
        par = par._parent.add_paragraph()
    par.alignment = align
    par.paragraph_format.space_after = Pt(space_after)
    par.paragraph_format.space_before = Pt(space_before)
    run = par.add_run(text)
    run.font.name = DOC_FONT
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.all_caps = caps
    run.font.color.rgb = RGBColor.from_string(color)
    return par


def keep_with_next(par) -> None:
    node = OxmlElement("w:keepNext")
    node.set(qn("w:val"), "true")
    par._p.get_or_add_pPr().append(node)


def add_par(doc, text="", **kwargs):
    par = doc.add_paragraph()
    if text:
        write(par, text, **kwargs)
    else:
        par.paragraph_format.space_after = Pt(kwargs.get("space_after", 0))
    return par


def section_heading(doc, text: str, page_break_before: bool = False) -> None:
    par = add_par(doc, text, size=12, bold=True, caps=True, space_before=14, space_after=5)
    # A standalone add_page_break() paragraph would first overflow onto a blank
    # page of its own, so the break rides on the heading instead.
    par.paragraph_format.page_break_before = page_break_before
    pBdr = OxmlElement("w:pBdr")
    bottom = OxmlElement("w:bottom")
    bottom.set(qn("w:val"), "single")
    bottom.set(qn("w:sz"), "18")
    bottom.set(qn("w:space"), "4")
    bottom.set(qn("w:color"), HEX_CYAN)
    pBdr.append(bottom)
    par._p.get_or_add_pPr().append(pBdr)


# --- document ---------------------------------------------------------------
def build_document(output: Path, assets: Path) -> None:
    hero = assets / "hero.png"
    footer_mark = assets / "footer.png"
    build_hero(hero)
    build_footer_mark(footer_mark)

    doc = Document()
    section = doc.sections[0]
    section.page_width = Cm(PAGE_WIDTH_CM)
    section.page_height = Cm(PAGE_HEIGHT_CM)
    section.top_margin = Cm(1.2)
    section.bottom_margin = Cm(1.4)
    section.left_margin = Cm(MARGIN_CM)
    section.right_margin = Cm(MARGIN_CM)

    normal = doc.styles["Normal"]
    normal.font.name = DOC_FONT
    normal.font.size = Pt(9.5)
    normal.paragraph_format.space_after = Pt(0)

    # Hero banner
    hero_par = doc.add_paragraph()
    hero_par.alignment = WD_ALIGN_PARAGRAPH.CENTER
    hero_par.paragraph_format.space_after = Pt(12)
    hero_par.add_run().add_picture(str(hero), width=Cm(CONTENT_CM))

    # Title
    add_par(doc, QUOTE["name"], size=19, bold=True, space_after=2)
    add_par(
        doc,
        "Membresía corporativa de innovación y servicios asociados",
        size=10,
        color=HEX_GREY,
        space_after=9,
    )

    _info_card(doc)
    section_heading(doc, "Detalle de la propuesta")
    _lines_table(doc)
    _totals(doc)
    _approval_callout(doc)

    # Page two: terms and signature
    section_heading(doc, "Condiciones comerciales", page_break_before=True)
    add_par(doc, space_after=6)
    _terms(doc)
    section_heading(doc, "Aceptación")
    add_par(doc, space_after=8)
    _signature(doc)

    _footer(doc, footer_mark)

    output.parent.mkdir(parents=True, exist_ok=True)
    doc.save(str(output))


def _info_card(doc) -> None:
    fields = [
        ("Cliente", QUOTE["account"]),
        ("Nº presupuesto", QUOTE["number"]),
        ("Oportunidad", QUOTE["opportunity"]),
        ("Vigencia del servicio", f"{QUOTE['valid_from']} - {QUOTE['valid_to']}"),
    ]
    table = doc.add_table(rows=1, cols=4)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    clear_table_borders(table)
    for cell, (label, value) in zip(table.rows[0].cells, fields):
        shade(cell, HEX_MIST)
        cell_margins(cell, top=110, bottom=110, left=150, right=120)
        cell_border(cell, "top", HEX_CYAN, size=18)
        write(cell, label.upper(), size=7.5, bold=True, color=HEX_GREY, space_after=3)
        write(cell, value, size=10.5, bold=True, color=HEX_NAVY)
    fix_widths(table, [CONTENT_CM / 4] * 4)


# Amounts like "USD 200.000,00" need ~2.6cm of text room at 9.5pt; anything
# narrower makes Word wrap the currency onto its own line.
LINE_WIDTHS = [1.5, 6.2, 1.4, 3.0, 1.8, 3.7]
LINE_HEADERS = ["", "Producto", "Cant.", "Precio lista", "Dto.", "Importe neto"]


def _side_margins(column_index: int) -> dict:
    """Numeric columns get tighter side padding so amounts stay on one line."""
    if column_index >= 2:
        return {"left": 50, "right": 90}
    return {"left": 110, "right": 110}


def _lines_table(doc) -> None:
    table = doc.add_table(rows=1, cols=len(LINE_WIDTHS))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    clear_table_borders(table)

    header = table.rows[0]
    _repeat_header(header)
    for idx, (cell, label) in enumerate(zip(header.cells, LINE_HEADERS)):
        shade(cell, HEX_NAVY)
        cell_margins(cell, top=90, bottom=90, **_side_margins(idx))
        align = WD_ALIGN_PARAGRAPH.LEFT if idx <= 1 else WD_ALIGN_PARAGRAPH.RIGHT
        if label:
            write(cell, label.upper(), size=8, bold=True, color=HEX_WHITE, align=align)

    for resource, name, sku, blurb, is_child, qty, list_price, discount, net in LINES:
        row = table.add_row()
        row.cells[0].vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        for idx, cell in enumerate(row.cells):
            cell_margins(cell, top=70, bottom=70, **_side_margins(idx))
            cell_border(cell, "bottom", HEX_LINE)
            if not is_child:
                shade(cell, HEX_MIST)

        thumb_par = row.cells[0].paragraphs[0]
        thumb_par.alignment = WD_ALIGN_PARAGRAPH.CENTER
        thumb_par.paragraph_format.space_after = Pt(0)
        thumb_par.add_run().add_picture(
            str(STATIC_RESOURCES / f"{resource}.png"), width=Cm(1.05)
        )

        prefix = "- " if is_child else ""
        write(
            row.cells[1],
            f"{prefix}{name}",
            size=9.5,
            bold=not is_child,
            space_after=2,
        )
        write(row.cells[1], f"SKU {sku}", size=7.5, color=HEX_GREY, space_after=2)
        write(row.cells[1], blurb, size=7.5, color=HEX_GREY)

        right = WD_ALIGN_PARAGRAPH.RIGHT
        write(row.cells[2], qty, size=9.5, align=right)
        write(row.cells[3], list_price, size=9.5, align=right)
        write(
            row.cells[4],
            discount,
            size=9.5,
            bold=discount != "-",
            color=HEX_BLUE if discount != "-" else HEX_GREY,
            align=right,
        )
        write(row.cells[5], net, size=9.5, bold=True, align=right)

    fix_widths(table, LINE_WIDTHS)


def no_split(row) -> None:
    trPr = row._tr.get_or_add_trPr()
    node = OxmlElement("w:cantSplit")
    node.set(qn("w:val"), "true")
    trPr.append(node)


def _repeat_header(row) -> None:
    trPr = row._tr.get_or_add_trPr()
    header = OxmlElement("w:tblHeader")
    header.set(qn("w:val"), "true")
    trPr.append(header)


def _totals(doc) -> None:
    add_par(doc, space_after=6)
    label_w, value_w = 4.6, 4.4
    table = doc.add_table(rows=3, cols=2)
    clear_table_borders(table)
    table.alignment = WD_TABLE_ALIGNMENT.RIGHT

    rows = [
        ("Subtotal", QUOTE["subtotal"], False),
        (f"Descuento ({QUOTE['discount_pct']})", QUOTE["discount_amount"], False),
        ("Total propuesta", QUOTE["grand_total"], True),
    ]
    for index, (row, (label, value, emphasis)) in enumerate(zip(table.rows, rows)):
        for cell in row.cells:
            cell_margins(cell, top=80, bottom=80, left=120, right=110)
            if emphasis:
                shade(cell, HEX_NAVY)
            else:
                cell_border(cell, "bottom", HEX_LINE)
        color = HEX_WHITE if emphasis else HEX_GREY
        label_par = write(
            row.cells[0], label, size=10 if emphasis else 9.5, bold=emphasis, color=color
        )
        value_par = write(
            row.cells[1],
            value,
            size=12 if emphasis else 9.5,
            bold=True,
            color=HEX_WHITE if emphasis else HEX_NAVY,
            align=WD_ALIGN_PARAGRAPH.RIGHT,
        )
        # Without this the summary splits across pages and the grand total is orphaned.
        if index < len(rows) - 1:
            keep_with_next(label_par)
            keep_with_next(value_par)
    fix_widths(table, [label_w, value_w])


def _approval_callout(doc) -> None:
    add_par(doc, space_after=12)
    table = doc.add_table(rows=1, cols=1)
    clear_table_borders(table)
    no_split(table.rows[0])
    cell = table.rows[0].cells[0]
    shade(cell, HEX_MIST)
    cell_margins(cell, top=120, bottom=120, left=170, right=170)
    cell_border(cell, "left", HEX_CYAN, size=24)
    write(cell, "Descuento aprobado", size=9.5, bold=True, space_after=3)
    write(
        cell,
        f"El descuento del 15,00% sobre Ecosystem ({QUOTE['discount_amount'].lstrip('-')}) "
        f"fue aprobado el {QUOTE['approved_on']} conforme a la política de aprobación "
        "de descuentos de Plug and Play.",
        size=8.5,
        color=HEX_GREY,
    )
    fix_widths(table, [CONTENT_CM])


def _terms(doc) -> None:
    table = doc.add_table(rows=0, cols=2)
    clear_table_borders(table)
    for title, body in TERMS:
        row = table.add_row()
        for cell in row.cells:
            cell_margins(cell, top=80, bottom=80, left=0, right=140)
            cell_border(cell, "bottom", HEX_LINE)
        write(row.cells[0], title, size=9, bold=True)
        write(row.cells[1], body, size=8.5, color=HEX_GREY)
    fix_widths(table, [5.0, CONTENT_CM - 5.0])


def _signature(doc) -> None:
    table = doc.add_table(rows=1, cols=2)
    clear_table_borders(table)
    blocks = [
        ("Por Plug and Play", "Nombre y cargo", "Fecha"),
        (f"Por {QUOTE['account']}", "Nombre y cargo", "Fecha"),
    ]
    for cell, (title, who, when) in zip(table.rows[0].cells, blocks):
        cell_margins(cell, top=90, bottom=140, left=0, right=200)
        write(cell, title.upper(), size=8, bold=True, color=HEX_GREY, space_after=30)
        write(cell, who, size=8.5, color=HEX_GREY, space_after=14)
        cell_border(cell, "bottom", HEX_LINE)
        write(cell, when, size=8.5, color=HEX_GREY)
    fix_widths(table, [CONTENT_CM / 2] * 2)


def _footer(doc, mark: Path) -> None:
    footer = doc.sections[0].footer
    par = footer.paragraphs[0]
    par.alignment = WD_ALIGN_PARAGRAPH.LEFT
    par.paragraph_format.space_before = Pt(4)
    par.add_run().add_picture(str(mark), width=Cm(3.1))

    note = footer.add_paragraph()
    note.alignment = WD_ALIGN_PARAGRAPH.LEFT
    write(
        note,
        f"Propuesta comercial confidencial  |  Presupuesto {QUOTE['number']}  |  "
        f"{QUOTE['account']}  |  {QUOTE['currency']}",
        size=7.5,
        color=HEX_GREY,
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        type=Path,
        default=DEFAULT_OUTPUT,
        help=f"Where to write the template binary (default: {DEFAULT_OUTPUT})",
    )
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as tmp:
        build_document(args.output, Path(tmp))
    print(f"wrote {args.output} ({args.output.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
