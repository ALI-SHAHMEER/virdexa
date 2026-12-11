"""
Builds Virdexa FYP thesis:
  1. Runs pandoc on chapters 01-09 (skips 00_Cover_Page.md)
  2. Inserts cover_page.png as the first full-page section (0 margins)
  3. Applies FYP formatting throughout (Times New Roman, justified, headers/footers)
  4. Converts the DOCX to PDF via LibreOffice headless
"""

import subprocess
import sys
from pathlib import Path

try:
    from docx import Document
    from docx.shared import Pt, Cm, RGBColor, Inches
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
    from docx.oxml.ns import qn
    from docx.oxml import OxmlElement
except ImportError:
    subprocess.run([sys.executable, "-m", "pip", "install", "python-docx"], check=True)
    from docx import Document
    from docx.shared import Pt, Cm, RGBColor, Inches
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
    from docx.oxml.ns import qn
    from docx.oxml import OxmlElement

THESIS_DIR  = Path(__file__).parent
COVER_IMAGE = THESIS_DIR / "cover_page.png"   # real PNG cover page

# Pandoc processes chapters 01–09 only; cover page is the real PNG image
CHAPTER_FILES = [
    "01_Introduction.md",
    "02_Literature_Review.md",
    "03_SRS.md",
    "04_PRD.md",
    "05_System_Architecture.md",
    "06_Implementation.md",
    "07_QA_Testing.md",
    "08_Conclusion.md",
    "09_API_Documentation.md",
]

OUTPUT_DOCX = THESIS_DIR / "Virdexa_FYP_Thesis.docx"
OUTPUT_PDF  = THESIS_DIR / "Virdexa_FYP_Thesis.pdf"

HEADER_TEXT = "Virdexa — AI-Powered Satellite Crop Intelligence | SMIU FYP 2026"

# ── helpers ───────────────────────────────────────────────────────────────────

def _set_font(run, name="Times New Roman", size_pt=12, bold=None):
    run.font.name = name
    run.font.size = Pt(size_pt)
    if bold is not None:
        run.font.bold = bold
    rFonts = run._r.find(qn("w:rFonts"))
    if rFonts is None:
        rFonts = OxmlElement("w:rFonts")
        run._r.insert(0, rFonts)
    for attr in ("w:ascii", "w:hAnsi", "w:cs"):
        rFonts.set(qn(attr), name)


def _add_page_number(run):
    for tag, text in [("begin", None), (None, " PAGE "), ("end", None)]:
        if tag:
            el = OxmlElement("w:fldChar")
            el.set(qn("w:fldCharType"), tag)
            run._r.append(el)
        else:
            el = OxmlElement("w:instrText")
            el.text = text
            run._r.append(el)


# ── Step 2: pandoc → raw body DOCX ───────────────────────────────────────────

def _front_matter_md() -> Path | None:
    """Return a temp md file with Preface/Abstract/ToC/Lists from 00_Cover_Page.md,
    stripping the ASCII-art cover block (handled by the real PNG instead)."""
    src = THESIS_DIR / "00_Cover_Page.md"
    if not src.exists():
        return None
    content = src.read_text(encoding="utf-8")
    idx = content.find("## PREFACE")
    if idx == -1:
        return None
    tmp = THESIS_DIR / "_front_matter_tmp.md"
    tmp.write_text(content[idx:], encoding="utf-8")
    return tmp


def run_pandoc():
    print("[1/3] pandoc: Markdown chapters → body DOCX ...")
    front = _front_matter_md()
    md_paths = []
    if front:
        md_paths.append(str(front))
    for fname in CHAPTER_FILES:
        p = THESIS_DIR / fname
        if p.exists():
            md_paths.append(str(p))
        else:
            print(f"      WARNING: {fname} not found, skipping")

    cmd = [
        "pandoc",
        *md_paths,
        "--highlight-style=monochrome",
        "--wrap=none",
        "-o", str(OUTPUT_DOCX),
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if front and front.exists():
        front.unlink()
    if result.returncode != 0:
        print(f"      pandoc error:\n{result.stderr}")
        sys.exit(1)
    print(f"      OK → {OUTPUT_DOCX.name} ({OUTPUT_DOCX.stat().st_size // 1024} KB, raw)")


# ── Step 3: insert cover PNG + apply FYP formatting ──────────────────────────

def post_process():
    print("[2/3] python-docx: inserting cover image + formatting ...")
    doc = Document(str(OUTPUT_DOCX))
    body = doc.element.body

    # ── 1. Insert cover PNG as its own zero-margin first section ─────────────
    # Image paragraph — add to doc first so python-docx registers the relationship
    img_p = doc.add_paragraph()
    img_p.paragraph_format.space_before = Pt(0)
    img_p.paragraph_format.space_after  = Pt(0)
    img_p.paragraph_format.alignment    = WD_ALIGN_PARAGRAPH.CENTER
    img_p.add_run().add_picture(str(COVER_IMAGE), width=Cm(21), height=Cm(29.7))

    # Section-break paragraph: ends the zero-margin cover section
    brk_p  = doc.add_paragraph()
    pPr    = OxmlElement("w:pPr")
    sectPr = OxmlElement("w:sectPr")
    t = OxmlElement("w:type");  t.set(qn("w:val"), "nextPage");  sectPr.append(t)
    pgSz = OxmlElement("w:pgSz")
    pgSz.set(qn("w:w"), "11906"); pgSz.set(qn("w:h"), "16838")   # A4 in twips
    sectPr.append(pgSz)
    pgMar = OxmlElement("w:pgMar")
    for attr, val in [("w:top","0"),("w:right","0"),("w:bottom","0"),
                      ("w:left","0"),("w:header","0"),("w:footer","0"),("w:gutter","0")]:
        pgMar.set(qn(attr), val)
    sectPr.append(pgMar)
    pPr.append(sectPr)
    brk_p._element.insert(0, pPr)

    # Move both elements from end of body to position 0 and 1
    img_el = img_p._element
    brk_el = brk_p._element
    body.remove(img_el)
    body.remove(brk_el)
    body.insert(0, brk_el)   # index 1 after next line
    body.insert(0, img_el)   # index 0

    # ── 2. Main content margins ───────────────────────────────────────────────
    for section in doc.sections:
        section.top_margin    = Cm(1.3)
        section.bottom_margin = Cm(1.3)
        section.left_margin   = Cm(2.0)
        section.right_margin  = Cm(1.0)

    # ── 3. Header / footer on all sections ───────────────────────────────────
    for i, section in enumerate(doc.sections):
        if i == 0:
            # Cover section: blank header/footer
            section.different_first_page_header_footer = True
            try:
                section.first_page_header.paragraphs[0].clear()
            except Exception:
                pass
            continue
        hdr = section.header
        hdr.is_linked_to_previous = False
        hp = hdr.paragraphs[0] if hdr.paragraphs else hdr.add_paragraph()
        hp.clear()
        hp.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = hp.add_run(HEADER_TEXT)
        _set_font(r, size_pt=11)

        ftr = section.footer
        ftr.is_linked_to_previous = False
        fp = ftr.paragraphs[0] if ftr.paragraphs else ftr.add_paragraph()
        fp.clear()
        fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = fp.add_run()
        _set_font(r, size_pt=11)
        _add_page_number(r)

    # ── 4. Body paragraph formatting ─────────────────────────────────────────
    for para in doc.paragraphs:
        sname = para.style.name if para.style else ""

        if sname == "Heading 1":
            para.paragraph_format.alignment        = WD_ALIGN_PARAGRAPH.CENTER
            para.paragraph_format.space_before      = Pt(0)
            para.paragraph_format.space_after       = Pt(3)
            para.paragraph_format.page_break_before = True
            for run in para.runs:
                _set_font(run, size_pt=14, bold=True)
            continue

        if sname == "Heading 2":
            para.paragraph_format.alignment    = WD_ALIGN_PARAGRAPH.LEFT
            para.paragraph_format.space_before = Pt(5)
            para.paragraph_format.space_after  = Pt(1)
            for run in para.runs:
                _set_font(run, size_pt=12, bold=True)
            continue

        if sname == "Heading 3":
            para.paragraph_format.alignment    = WD_ALIGN_PARAGRAPH.LEFT
            para.paragraph_format.space_before = Pt(3)
            para.paragraph_format.space_after  = Pt(0)
            for run in para.runs:
                _set_font(run, size_pt=11, bold=True)
            continue

        if sname == "Heading 4":
            para.paragraph_format.alignment    = WD_ALIGN_PARAGRAPH.LEFT
            para.paragraph_format.space_before = Pt(2)
            para.paragraph_format.space_after  = Pt(0)
            for run in para.runs:
                _set_font(run, size_pt=11, bold=True)
                run.font.italic = True
            continue

        if sname in ("Source Code", "Verbatim Char", "Verbatim", "Code", "code", "verbatim"):
            para.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.LEFT
            for run in para.runs:
                run.font.name = "Courier New"
                run.font.size = Pt(8)
            continue

        para.paragraph_format.alignment    = WD_ALIGN_PARAGRAPH.JUSTIFY
        para.paragraph_format.space_after  = Pt(0)
        para.paragraph_format.line_spacing = 1.0
        for run in para.runs:
            cur = run.font.name or ""
            if "Courier" in cur or "Mono" in cur:
                run.font.size = Pt(8)
                continue
            bold_flag = run.font.bold
            _set_font(run, size_pt=11)
            run.font.bold = bold_flag

    # ── 5. Table text formatting ──────────────────────────────────────────────
    for table in doc.tables:
        for row in table.rows:
            for cell in row.cells:
                # Zero out cell internal padding
                tc   = cell._tc
                tcPr = tc.find(qn("w:tcPr"))
                if tcPr is None:
                    tcPr = OxmlElement("w:tcPr"); tc.insert(0, tcPr)
                tcMar = OxmlElement("w:tcMar")
                for side in ("top", "bottom", "left", "right"):
                    m = OxmlElement(f"w:{side}")
                    m.set(qn("w:w"), "40"); m.set(qn("w:type"), "dxa")
                    tcMar.append(m)
                existing = tcPr.find(qn("w:tcMar"))
                if existing is not None:
                    tcPr.remove(existing)
                tcPr.append(tcMar)

                for para in cell.paragraphs:
                    para.paragraph_format.space_before = Pt(0)
                    para.paragraph_format.space_after  = Pt(0)
                    para.paragraph_format.line_spacing = 1.0
                    for run in para.runs:
                        bold_flag = run.font.bold
                        _set_font(run, size_pt=9)
                        run.font.bold = bold_flag

    doc.save(str(OUTPUT_DOCX))
    print(f"      OK → {OUTPUT_DOCX.name} ({OUTPUT_DOCX.stat().st_size // 1024} KB, formatted)")


# ── Step 4: LibreOffice → PDF ─────────────────────────────────────────────────

def convert_to_pdf():
    print("[3/3] LibreOffice: DOCX → PDF ...")
    result = subprocess.run(
        ["libreoffice", "--headless", "--convert-to", "pdf",
         "--outdir", str(THESIS_DIR), str(OUTPUT_DOCX)],
        capture_output=True, text=True,
    )
    if result.returncode != 0:
        print(f"      error:\n{result.stderr}")
        sys.exit(1)
    if OUTPUT_PDF.exists():
        print(f"      OK → {OUTPUT_PDF.name} ({OUTPUT_PDF.stat().st_size // 1024} KB)")


# ── Entry point ───────────────────────────────────────────────────────────────

def main():
    print("=" * 60)
    print("Virdexa FYP Thesis Builder")
    print(f"Output: {THESIS_DIR}")
    print("=" * 60)
    run_pandoc()
    post_process()
    convert_to_pdf()
    print("=" * 60)
    print(f"  DOCX → {OUTPUT_DOCX}")
    print(f"  PDF  → {OUTPUT_PDF}")
    print("=" * 60)


if __name__ == "__main__":
    main()
