"""Build the PlugAndPlay_Contract_Template document-generation template.

Same idea as generate_pnp_quote_template.py -- every figure is baked into the
.docx so the generated contract always renders the AI CoE demo deal -- with one
addition: the six Plug & Play library clauses are wrapped in Structured Document
Tags so the Salesforce Contracts Connector for Word lists them as library
clauses instead of plain text. Without the SDTs the add-in reports "0 Clauses"
even though the DocumentAuthoredContent records exist in the org.

The clause ids and guids come from build/pnp_clm_manifest.json, which
provision_pnp_clm.py --stage clauses writes. The guid in each SDT has to match
the DocAuthoredContentIdentifier of its DocumentAuthoredContent record.

The script owns one artifact:
  * unpackaged/post_pnp_clm/documentTemplates/PlugAndPlay_Contract_Template_1.dt

Usage:
    python scripts/pnp/generate_pnp_contract_template.py [--output PATH]
"""

from __future__ import annotations

import argparse
import hashlib
import json
import random
import sys
import tempfile
from pathlib import Path

from docx import Document
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

from generate_pnp_quote_template import (  # noqa: E402
    CONTENT_CM,
    CYAN,
    DOC_FONT,
    FONT_BLACK_CONDENSED,
    FONT_BOLD,
    FONT_MEDIUM,
    HEX_BLUE,
    HEX_CYAN,
    HEX_GREY,
    HEX_LINE,
    HEX_MIST,
    HEX_NAVY,
    HEX_WHITE,
    LINE_HEADERS,
    LINE_WIDTHS,
    LINES,
    MARGIN_CM,
    NAVY,
    NAVY_DEEP,
    PAGE_HEIGHT_CM,
    PAGE_WIDTH_CM,
    STATIC_RESOURCES,
    WHITE,
    _lerp,
    _repeat_header,
    _side_margins,
    add_par,
    build_footer_mark,
    cell_border,
    cell_margins,
    clear_table_borders,
    fix_widths,
    font,
    no_split,
    section_heading,
    shade,
    write,
)
from pnp_clm_clauses import CLAUSES, CLAUSE_SET_NAME, clause_plain_text  # noqa: E402

DEFAULT_OUTPUT = Path(
    "unpackaged/post_pnp_clm/documentTemplates/PlugAndPlay_Contract_Template_1.dt"
)
MANIFEST = Path("build/pnp_clm_manifest.json")

# --- The mocked contract ----------------------------------------------------
CONTRACT = {
    "title": "Contrato de Membresía Corporativa",
    "account": "S4G",
    "account_legal": "S4G Consulting, S.L.",
    "supplier_legal": "Plug and Play Tech Center, S.L.",
    "quote_number": "00000020",
    "opportunity": "S4G - AI CoE",
    "start": "16/07/2026",
    "end": "15/07/2027",
    "term": "12 meses",
    "currency": "USD",
    "subtotal": "USD 340.000,00",
    "discount_pct": "8,82%",
    "discount_amount": "-USD 30.000,00",
    "grand_total": "USD 310.000,00",
    "kickoff": "02/11/2026",
    "renewal": "15/07/2027",
    "program_manager": "Diego Salas - Program Manager, Plug & Play Silicon Valley",
    "sponsor": "Elena Ferrer - Chief Innovation Officer, S4G",
    "approver": "Marta Ibáñez - Sales Manager, Plug & Play",
    "approved_on": "11/09/2026",
}

PROGRAM_TERMS = [
    ("Duración de la membresía", CONTRACT["term"]),
    ("Fecha de kickoff", CONTRACT["kickoff"]),
    ("Workshops incluidos", "2 workshops de innovación"),
    ("Horas de marketing incluidas", "8 horas de soporte"),
    ("Formato del evento", "Presencial (Madrid)"),
    ("Program Manager asignado", "Diego Salas"),
    ("Sponsor ejecutivo del cliente", "Elena Ferrer"),
    ("Ventana de renovación", f"Preaviso de 60 días antes del {CONTRACT['renewal']}"),
]


def build_hero(path: Path) -> None:
    """Navy banner, same lockup as the proposal but titled as a contract."""
    ss = 2
    w, h = 2100 * ss, 470 * ss
    img = Image.new("RGB", (w, h), NAVY_DEEP)
    d = ImageDraw.Draw(img, "RGBA")

    for x in range(0, w, 4):
        d.rectangle([x, 0, x + 4, h], fill=_lerp(NAVY_DEEP, NAVY, x / w))

    d.ellipse([w - 560 * ss, -210 * ss, w + 180 * ss, 420 * ss], fill=(48, 162, 205, 46))
    d.ellipse([w - 360 * ss, 100 * ss, w + 260 * ss, 620 * ss], fill=(2, 244, 228, 30))
    for i in range(9):
        x = w - (520 - i * 46) * ss
        d.line([(x, h), (x + 126 * ss, 0)], fill=(2, 244, 228, 26), width=3 * ss)

    d.rectangle([0, h - 11 * ss, w, h], fill=CYAN)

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
        "CONTRATO DE MEMBRESÍA",
        font=font(FONT_BOLD, 58 * ss),
        fill=WHITE,
    )
    d.rectangle([128 * ss, 340 * ss, 372 * ss, 348 * ss], fill=CYAN)
    d.text(
        (128 * ss, 370 * ss),
        f"Presupuesto {CONTRACT['quote_number']}  |  Vigente desde {CONTRACT['start']}",
        font=font(FONT_MEDIUM, 28 * ss),
        fill=(205, 216, 235),
    )

    img.resize((w // ss, h // ss), Image.LANCZOS).save(path, "PNG")


# --- SDT wrapping -----------------------------------------------------------
def wrap_in_clause_sdt(paragraphs: list, clause: dict, entry: dict) -> None:
    """Move the clause paragraphs inside a w:sdt the Word add-in recognises."""
    text = clause_plain_text(clause)
    tag = json.dumps(
        {
            "entityId": entry["id"],
            "type": "Clause",
            "title": entry["name"],
            "language": "Spanish",
            "category": CLAUSE_SET_NAME,
            "generateSource": "Library",
            "controlId": random.randint(100000000, 999999999),
            "guid": entry["guid"],
            "checksum": hashlib.sha256(text.encode("utf-8")).hexdigest(),
        },
        separators=(",", ":"),
        ensure_ascii=False,
    )

    sdt = OxmlElement("w:sdt")
    sdt_pr = OxmlElement("w:sdtPr")
    alias = OxmlElement("w:alias")
    alias.set(qn("w:val"), "Clause")
    tag_node = OxmlElement("w:tag")
    tag_node.set(qn("w:val"), tag)
    sdt_pr.append(alias)
    sdt_pr.append(tag_node)
    sdt.append(sdt_pr)
    sdt_content = OxmlElement("w:sdtContent")
    sdt.append(sdt_content)

    first = paragraphs[0]._p
    body = first.getparent()
    body.insert(list(body).index(first), sdt)
    for par in paragraphs:
        body.remove(par._p)
        sdt_content.append(par._p)


def load_manifest() -> list[dict]:
    if not MANIFEST.exists():
        raise SystemExit(
            f"Falta {MANIFEST}. Ejecuta antes:\n"
            "  python scripts/pnp/provision_pnp_clm.py --stage clauses"
        )
    entries = json.loads(MANIFEST.read_text(encoding="utf-8"))["clauses"]
    if len(entries) != len(CLAUSES):
        raise SystemExit(
            f"El manifiesto tiene {len(entries)} clausulas y el catalogo {len(CLAUSES)}."
        )
    return entries


# --- document ---------------------------------------------------------------
def build_document(output: Path, assets: Path) -> None:
    entries = load_manifest()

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

    hero_par = doc.add_paragraph()
    hero_par.alignment = WD_ALIGN_PARAGRAPH.CENTER
    hero_par.paragraph_format.space_after = Pt(12)
    hero_par.add_run().add_picture(str(hero), width=Cm(CONTENT_CM))

    add_par(doc, CONTRACT["title"], size=19, bold=True, space_after=2)
    add_par(
        doc,
        "Membresía corporativa de innovación y servicios asociados, derivada del "
        f"presupuesto {CONTRACT['quote_number']} aprobado el {CONTRACT['approved_on']}.",
        size=10,
        color=HEX_GREY,
        space_after=9,
    )

    _parties(doc)
    section_heading(doc, "Condiciones económicas")
    _lines_table(doc)
    _totals(doc)
    _approval_callout(doc)

    section_heading(doc, "Condiciones del programa", page_break_before=True)
    add_par(doc, space_after=6)
    _program_terms(doc)

    section_heading(doc, "Cláusulas contractuales", page_break_before=True)
    add_par(doc, space_after=6)
    _clauses(doc, entries)

    section_heading(doc, "Firma")
    add_par(doc, space_after=8)
    _signature(doc)

    _footer(doc, footer_mark)

    output.parent.mkdir(parents=True, exist_ok=True)
    doc.save(str(output))


def _parties(doc) -> None:
    fields = [
        ("Proveedor", CONTRACT["supplier_legal"]),
        ("Cliente", CONTRACT["account_legal"]),
        ("Vigencia", f"{CONTRACT['start']} - {CONTRACT['end']}"),
        ("Oportunidad", CONTRACT["opportunity"]),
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
        write(row.cells[1], f"{prefix}{name}", size=9.5, bold=not is_child, space_after=2)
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


def _totals(doc) -> None:
    add_par(doc, space_after=6)
    table = doc.add_table(rows=3, cols=2)
    clear_table_borders(table)
    table.alignment = WD_TABLE_ALIGNMENT.RIGHT

    rows = [
        ("Subtotal", CONTRACT["subtotal"], False),
        (f"Descuento ({CONTRACT['discount_pct']})", CONTRACT["discount_amount"], False),
        ("Valor del contrato", CONTRACT["grand_total"], True),
    ]
    for row, (label, value, emphasis) in zip(table.rows, rows):
        for cell in row.cells:
            cell_margins(cell, top=80, bottom=80, left=120, right=110)
            if emphasis:
                shade(cell, HEX_NAVY)
            else:
                cell_border(cell, "bottom", HEX_LINE)
        color = HEX_WHITE if emphasis else HEX_GREY
        write(row.cells[0], label, size=10 if emphasis else 9.5, bold=emphasis, color=color)
        write(
            row.cells[1],
            value,
            size=12 if emphasis else 9.5,
            bold=True,
            color=HEX_WHITE if emphasis else HEX_NAVY,
            align=WD_ALIGN_PARAGRAPH.RIGHT,
        )
    fix_widths(table, [4.6, 4.4])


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
        f"El descuento del 15,00% sobre Ecosystem ({CONTRACT['discount_amount'].lstrip('-')}) "
        f"fue aprobado el {CONTRACT['approved_on']} por {CONTRACT['approver']}. El descuento "
        "está condicionado al cumplimiento del compromiso de permanencia de "
        f"{CONTRACT['term']}.",
        size=8.5,
        color=HEX_GREY,
    )
    fix_widths(table, [CONTENT_CM])


def _program_terms(doc) -> None:
    table = doc.add_table(rows=0, cols=2)
    clear_table_borders(table)
    for label, value in PROGRAM_TERMS:
        row = table.add_row()
        for cell in row.cells:
            cell_margins(cell, top=80, bottom=80, left=0, right=140)
            cell_border(cell, "bottom", HEX_LINE)
        write(row.cells[0], label, size=9, bold=True)
        write(row.cells[1], value, size=8.5, color=HEX_GREY)
    fix_widths(table, [6.2, CONTENT_CM - 6.2])


def _clauses(doc, entries: list[dict]) -> None:
    for clause, entry in zip(CLAUSES, entries):
        paragraphs = [
            add_par(doc, str(clause["heading"]), size=9.5, bold=True, space_after=4)
        ]
        for body in clause["paragraphs"]:
            paragraphs.append(add_par(doc, body, size=8.5, color=HEX_GREY, space_after=9))
        wrap_in_clause_sdt(paragraphs, clause, entry)


def _signature(doc) -> None:
    table = doc.add_table(rows=1, cols=2)
    clear_table_borders(table)
    blocks = [
        ("Por Plug and Play", CONTRACT["program_manager"]),
        (f"Por {CONTRACT['account']}", CONTRACT["sponsor"]),
    ]
    for cell, (title, who) in zip(table.rows[0].cells, blocks):
        cell_margins(cell, top=90, bottom=140, left=0, right=200)
        write(cell, title.upper(), size=8, bold=True, color=HEX_GREY, space_after=30)
        write(cell, who, size=8.5, color=HEX_GREY, space_after=14)
        cell_border(cell, "bottom", HEX_LINE)
        write(cell, "Fecha", size=8.5, color=HEX_GREY)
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
        f"Contrato confidencial  |  Presupuesto {CONTRACT['quote_number']}  |  "
        f"{CONTRACT['account']}  |  {CONTRACT['currency']}",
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
