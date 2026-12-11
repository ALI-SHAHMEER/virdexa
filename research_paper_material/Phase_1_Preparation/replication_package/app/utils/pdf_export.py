"""Virdexa PDF Report — Bilingual (English + Urdu), farmer-friendly language."""
from datetime import datetime
import io

import arabic_reshaper
from bidi.algorithm import get_display
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import cm
from reportlab.lib import colors
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table,
    TableStyle, HRFlowable
)
from reportlab.lib.enums import TA_CENTER, TA_LEFT, TA_RIGHT
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

# ── Register Urdu font ─────────────────────────────────────────────────────────
_URDU_FONT = "NotoNaskhArabic"
_URDU_FONT_PATH = "/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf"
try:
    pdfmetrics.registerFont(TTFont(_URDU_FONT, _URDU_FONT_PATH))
    _HAS_URDU = True
except Exception:
    _HAS_URDU = False

# ── Colours ────────────────────────────────────────────────────────────────────
C_GREEN  = colors.HexColor("#1a6b35")
C_DARK   = colors.HexColor("#0b1f10")
C_GOLD   = colors.HexColor("#d4a017")
C_RED    = colors.HexColor("#dc2626")
C_PURPLE = colors.HexColor("#7c3aed")
C_BLUE   = colors.HexColor("#2563eb")
C_MUTED  = colors.HexColor("#6b7280")
C_BORDER = colors.HexColor("#e2e8e4")
C_WHITE  = colors.white
C_LIGHT  = colors.HexColor("#f0fdf4")


def _ur(text: str) -> str:
    """Shape Urdu/Arabic text for correct RTL rendering in ReportLab."""
    if not _HAS_URDU:
        return text
    reshaped = arabic_reshaper.reshape(text)
    return get_display(reshaped)


def _urdu_para(text: str, size: int = 10, color=None, bold: bool = False, center: bool = False) -> Paragraph:
    font = _URDU_FONT if _HAS_URDU else "Helvetica"
    align = TA_CENTER if center else TA_RIGHT
    style = ParagraphStyle(
        "urdu",
        fontName=font,
        fontSize=size,
        textColor=color or C_MUTED,
        alignment=align,
        leading=size + 6,
        wordWrap='RTL',
    )
    return Paragraph(_ur(text), style)


def S(n, **k): return ParagraphStyle(n, **k)
def P(text, style): return Paragraph(text, style)


def _section_header(en: str, ur: str) -> Table:
    """Two-column section header: English left, Urdu right."""
    en_style = S("h2", fontSize=12, textColor=C_GREEN,
                 fontName="Helvetica-Bold", leading=18)
    t = Table(
        [[P(en, en_style), _urdu_para(ur, size=11, color=C_GREEN)]],
        colWidths=None,
    )
    t.setStyle(TableStyle([
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("TOPPADDING", (0, 0), (-1, -1), 10),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
    ]))
    return t


def _bilingual_table(rows_en_ur_val_status, col_widths, header_en, header_ur, extras=None):
    """
    Table with columns: English Label | Urdu Label | Value | Status
    rows_en_ur_val_status: list of (english, urdu, value, status_text, status_color)
    """
    font = _URDU_FONT if _HAS_URDU else "Helvetica"
    hdr_style   = S("th", fontSize=9, textColor=C_WHITE, fontName="Helvetica-Bold")
    val_style   = S("td", fontSize=9, textColor=colors.black, fontName="Helvetica")
    ur_style    = ParagraphStyle("urtd", fontName=font, fontSize=9,
                                 textColor=C_MUTED, alignment=TA_RIGHT,
                                 leading=15, wordWrap='RTL')

    rows = [[
        P(header_en, hdr_style),
        _urdu_para(header_ur, size=9, color=C_WHITE, center=False),
        P("Value", hdr_style),
        P("Status", hdr_style),
    ]]
    for (en, ur, val, status, sc) in rows_en_ur_val_status:
        status_style = S("st", fontSize=9, fontName="Helvetica-Bold", textColor=sc)
        rows.append([
            P(en, val_style),
            Paragraph(_ur(ur), ur_style),
            P(str(val), val_style),
            P(status, status_style),
        ])

    t = Table(rows, colWidths=col_widths)
    style = [
        ("BACKGROUND",    (0, 0), (-1, 0), C_DARK),
        ("TEXTCOLOR",     (0, 0), (-1, 0), C_WHITE),
        ("FONTNAME",      (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTSIZE",      (0, 0), (-1, -1), 9),
        ("ROWBACKGROUNDS",(0, 1), (-1, -1), [C_LIGHT, C_WHITE]),
        ("GRID",          (0, 0), (-1, -1), 0.5, C_BORDER),
        ("TOPPADDING",    (0, 0), (-1, -1), 8),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 8),
        ("LEFTPADDING",   (0, 0), (-1, -1), 10),
        ("VALIGN",        (0, 0), (-1, -1), "MIDDLE"),
        ("ALIGN",         (2, 0), (3, -1), "CENTER"),
    ]
    if extras:
        style += extras
    t.setStyle(TableStyle(style))
    return t


def _status_color(status: str) -> colors.Color:
    s = status.lower()
    if any(x in s for x in ["good", "healthy", "normal", "adequate", "well", "high", "excellent", "dense"]):
        return C_GREEN
    if any(x in s for x in ["fair", "moderate", "mild", "low"]):
        return C_GOLD
    return C_RED


def generate_report(analysis_data: dict) -> bytes:
    buf = io.BytesIO()
    doc = SimpleDocTemplate(buf, pagesize=A4,
                            leftMargin=1.8*cm, rightMargin=1.8*cm,
                            topMargin=1.5*cm, bottomMargin=1.5*cm)
    story = []
    W = A4[0] - 3.6*cm

    d     = analysis_data
    idx   = d.get("vegetation_indices", {})
    stress= d.get("crop_stress", {})
    irrig = d.get("irrigation", {})
    yld   = d.get("yield_prediction", {})
    soil  = d.get("soil_assessment", {})
    vra   = d.get("vra_zones", {})
    pred  = stress.get("prediction", "—")
    conf  = stress.get("confidence", 0)
    sc    = {"Healthy": C_GREEN, "Stressed": C_GOLD, "Diseased": C_RED}.get(pred, C_MUTED)
    now   = datetime.now().strftime("%d %B %Y  %H:%M")
    field = d.get("field_name") or "Field"
    crop  = (d.get("crop_type") or "").title()

    # ── HEADER ─────────────────────────────────────────────────────────────────
    ur_font = _URDU_FONT if _HAS_URDU else "Helvetica"
    hdr = Table([[
        P("<font color='#ffffff' size='16'><b>🌿 Virdexa</b></font><br/>"
          "<font color='#86efac' size='8'>Satellite Crop Intelligence</font>",
          S("hh", fontSize=16, textColor=C_WHITE, fontName="Helvetica-Bold", leading=26)),
        Paragraph(
            _ur("زرعی سنس — فصل رپورٹ"),
            ParagraphStyle("urh", fontName=ur_font, fontSize=13, textColor=C_WHITE,
                           alignment=TA_CENTER, leading=20, wordWrap='RTL')
        ),
        P(f"<font color='#86efac' size='8'>{now}</font>",
          S("hr", fontSize=8, textColor=C_WHITE, fontName="Helvetica",
            alignment=TA_RIGHT, leading=14)),
    ]], colWidths=[W*0.40, W*0.35, W*0.25])
    hdr.setStyle(TableStyle([
        ("BACKGROUND",    (0, 0), (-1, -1), C_DARK),
        ("TOPPADDING",    (0, 0), (-1, -1), 16),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 16),
        ("LEFTPADDING",   (0, 0), (0, -1), 20),
        ("VALIGN",        (0, 0), (-1, -1), "MIDDLE"),
    ]))
    story += [hdr, Spacer(1, 0.4*cm)]

    # Title
    story.append(Table([[
        P("Crop Field Report",
          S("t", fontSize=20, fontName="Helvetica-Bold", textColor=C_DARK, leading=28)),
        Paragraph(_ur("فصل کا جائزہ"),
                  ParagraphStyle("urt", fontName=ur_font, fontSize=16,
                                 textColor=C_GREEN, alignment=TA_RIGHT,
                                 leading=24, wordWrap='RTL')),
    ]], colWidths=[W*0.55, W*0.45]))
    story.append(P(f"{field}  ·  {crop}  ·  {now}",
                   S("s", fontSize=10, fontName="Helvetica", textColor=C_MUTED, spaceAfter=4)))
    story.append(HRFlowable(width="100%", thickness=3, color=C_GREEN, spaceAfter=12))

    # ── SUMMARY BANNER ─────────────────────────────────────────────────────────
    ndvi_v  = idx.get("ndvi") or 0
    irr_txt = irrig.get("recommendation", "—").replace("_", " ").title()
    yld_val = yld.get("predicted_yield_tha", 0)

    pred_ur = {"Healthy": "صحت مند", "Stressed": "دباؤ میں", "Diseased": "بیمار"}.get(pred, pred)
    irr_ur  = {"Irrigate Now": "ابھی آبپاشی کریں",
                "Irrigate Soon": "جلد آبپاشی کریں",
                "No Irrigation": "آبپاشی ضروری نہیں"}.get(irr_txt, irr_txt)

    def banner_cell(en_label, ur_label, main_val, color_hex):
        return Table([[
            P(f"<font size='8' color='#86efac'>{en_label}</font>",
              S("bl", fontSize=8, textColor=C_WHITE, fontName="Helvetica",
                leading=12, alignment=TA_CENTER)),
            Paragraph(_ur(ur_label),
                      ParagraphStyle("bur", fontName=ur_font, fontSize=8,
                                     textColor=colors.HexColor("#86efac"),
                                     alignment=TA_CENTER, leading=12, wordWrap='RTL')),
        ], [
            P(f"<font size='13' color='{color_hex}'><b>{main_val}</b></font>",
              S("bv", fontSize=13, textColor=C_WHITE, fontName="Helvetica-Bold",
                leading=18, alignment=TA_CENTER, spaceAfter=0)),
        ]])

    def simple_banner(en, ur, val, col="#86efac"):
        return P(
            f"<font size='8' color='#86efac'>{en}</font><br/>"
            f"<font size='12' color='{col}'><b>{val}</b></font>",
            S("bc", fontSize=8, textColor=C_WHITE, fontName="Helvetica",
              leading=20, alignment=TA_CENTER))

    pred_color = "#1a6b35" if pred == "Healthy" else "#dc2626" if pred == "Diseased" else "#d4a017"
    banner_data = [[
        simple_banner("Crop Health", pred, pred, pred_color),
        simple_banner("Water Status", irr_txt, irr_txt, "#93c5fd"),
        simple_banner("Est. Yield", f"{yld_val:.1f} t/ha", f"{yld_val:.1f} t/ha", "#c4b5fd"),
        Paragraph(_ur(f"صحت مند: {pred_ur}\n{irr_ur}"),
                  ParagraphStyle("burb", fontName=ur_font, fontSize=9,
                                 textColor=C_WHITE, alignment=TA_CENTER,
                                 leading=16, wordWrap='RTL')),
    ]]
    banner = Table(banner_data, colWidths=[W*0.25, W*0.25, W*0.22, W*0.28])
    banner.setStyle(TableStyle([
        ("BACKGROUND",    (0, 0), (-1, -1), C_DARK),
        ("TOPPADDING",    (0, 0), (-1, -1), 12),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 12),
        ("LINEAFTER",     (0, 0), (2, -1), 0.5, colors.HexColor("#1a3a24")),
        ("ALIGN",         (0, 0), (-1, -1), "CENTER"),
        ("VALIGN",        (0, 0), (-1, -1), "MIDDLE"),
    ]))
    story += [banner, Spacer(1, 0.5*cm)]

    # ── 1. CROP CONDITION ──────────────────────────────────────────────────────
    story.append(_section_header("1. Crop Condition", "۱. فصل کی حالت"))

    def ndvi_status(v):
        if v >= 0.6: return ("Excellent", C_GREEN)
        if v >= 0.4: return ("Good",      colors.HexColor("#84CC16"))
        if v >= 0.2: return ("Fair",      C_GOLD)
        return ("Poor — needs attention", C_RED)

    def evi_status(v):
        if v >= 0.5: return ("Excellent", C_GREEN)
        if v >= 0.3: return ("Good",      colors.HexColor("#84CC16"))
        if v >= 0.1: return ("Fair",      C_GOLD)
        return ("Poor",      C_RED)

    def ndwi_status(v):
        if v >= 0.2:  return ("Well watered",     C_GREEN)
        if v >= 0.0:  return ("Adequate",          colors.HexColor("#84CC16"))
        if v >= -0.2: return ("Mild water stress", C_GOLD)
        return ("Needs irrigation now", C_RED)

    def ndre_status(v):
        if v >= 0.4: return ("Well nourished",        C_GREEN)
        if v >= 0.2: return ("Adequate",               colors.HexColor("#84CC16"))
        if v >= 0.1: return ("Low — add fertiliser",   C_GOLD)
        return ("Deficient — fertilise now", C_RED)

    def lai_status(v):
        if v >= 4: return ("Dense canopy",  C_GREEN)
        if v >= 2: return ("Good coverage", colors.HexColor("#84CC16"))
        if v >= 1: return ("Sparse",        C_GOLD)
        return ("Very sparse", C_RED)

    ndvi_v_val = idx.get("ndvi") or 0
    evi_v      = idx.get("evi")  or 0
    ndwi_v     = idx.get("ndwi") or 0
    ndre_v     = idx.get("ndre") or 0
    lai_v      = idx.get("lai")  or 0

    ns, nc = ndvi_status(ndvi_v_val)
    es, ec = evi_status(evi_v)
    ws, wc = ndwi_status(ndwi_v)
    rs, rc = ndre_status(ndre_v)
    ls, lc = lai_status(lai_v)

    cond_rows = [
        ("Crop Health",   "فصل کی صحت",    f"{ndvi_v_val:.2f}", ns, nc),
        ("Crop Density",  "فصل کی گھنائی",  f"{evi_v:.2f}",      es, ec),
        ("Water Level",   "پانی کی سطح",    f"{ndwi_v:.2f}",     ws, wc),
        ("Nutrition",     "غذائیت",          f"{ndre_v:.2f}",     rs, rc),
        ("Leaf Cover",    "پتوں کا احاطہ",  f"{lai_v:.1f}",      ls, lc),
    ]
    story.append(_bilingual_table(
        cond_rows,
        col_widths=[W*0.22, W*0.22, W*0.16, W*0.40],
        header_en="Measurement", header_ur="پیمائش"
    ))
    story.append(Spacer(1, 0.4*cm))

    # ── 2. CROP HEALTH ─────────────────────────────────────────────────────────
    story.append(_section_header("2. Crop Health Result", "۲. فصل کی صحت کا نتیجہ"))

    pred_ur_full = {"Healthy": "صحت مند", "Stressed": "دباؤ میں", "Diseased": "بیمار"}.get(pred, pred)
    conf_pct = f"{conf*100:.0f}%"

    ur_font_style = ParagraphStyle("urp", fontName=ur_font, fontSize=10,
                                   textColor=sc, alignment=TA_RIGHT,
                                   leading=16, wordWrap='RTL')
    result_tbl = Table([[
        P(f"Result: <b>{pred}</b>",
          S("rp", fontSize=12, fontName="Helvetica-Bold", textColor=sc, leading=18)),
        Paragraph(_ur(f"نتیجہ: {pred_ur_full}"), ur_font_style),
        P(f"Certainty: <b>{conf_pct}</b>",
          S("cp", fontSize=11, fontName="Helvetica-Bold", textColor=C_MUTED, leading=18)),
    ]], colWidths=[W*0.33, W*0.34, W*0.33])
    result_tbl.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), sc.clone(alpha=0.08) if hasattr(sc, 'clone') else C_LIGHT),
        ("TOPPADDING",    (0, 0), (-1, -1), 12),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 12),
        ("LEFTPADDING",   (0, 0), (-1, -1), 14),
        ("GRID",          (0, 0), (-1, -1), 0.5, C_BORDER),
        ("VALIGN",        (0, 0), (-1, -1), "MIDDLE"),
    ]))
    story.append(result_tbl)
    story.append(Spacer(1, 0.4*cm))

    # ── 3. IRRIGATION ──────────────────────────────────────────────────────────
    story.append(_section_header("3. Irrigation Advice", "۳. آبپاشی کی ہدایت"))

    irr_rec   = irrig.get("recommendation", "—").replace("_", " ").title()
    moisture  = irrig.get("soil_moisture_pct", 0)
    water_mm  = irrig.get("water_amount_mm", 0)
    irr_conf  = irrig.get("confidence", 0) * 100

    moisture_s = "Good"  if moisture >= 50 else "Low — irrigate" if moisture < 30 else "Fair"
    moisture_c = C_GREEN if moisture >= 50 else C_RED if moisture < 30 else C_GOLD
    water_s    = "No irrigation needed" if water_mm < 5 else f"Apply {water_mm:.0f} mm of water"

    irr_rows = [
        ("Action",        "کیا کریں",        irr_rec,            irr_rec,   _status_color(irr_rec)),
        ("Soil Moisture", "مٹی کی نمی",      f"{moisture:.0f}%", moisture_s, moisture_c),
        ("Water Needed",  "پانی کی ضرورت",  f"{water_mm:.0f} mm", water_s,  C_BLUE if water_mm > 5 else C_GREEN),
    ]
    story.append(_bilingual_table(
        irr_rows, [W*0.22, W*0.22, W*0.16, W*0.40],
        header_en="Item", header_ur="تفصیل"
    ))
    story.append(Spacer(1, 0.4*cm))

    # ── 4. YIELD PREDICTION ────────────────────────────────────────────────────
    story.append(_section_header("4. Expected Harvest", "۴. متوقع پیداوار"))

    yld_val_v   = yld.get("predicted_yield_tha", 0)
    yld_min     = yld.get("yield_lower_bound", 0)
    yld_max     = yld.get("yield_upper_bound", 0)
    harvest_pct = yld.get("harvest_readiness_pct", 0)
    harvest_s   = "Ready to harvest" if harvest_pct >= 80 else \
                  "Almost ready"     if harvest_pct >= 60 else \
                  "Not ready yet"
    harvest_c   = C_GREEN if harvest_pct >= 80 else C_GOLD if harvest_pct >= 60 else C_RED

    yld_rows = [
        ("Expected Yield",    "متوقع پیداوار",          f"{yld_val_v:.1f} t/ha", f"{yld_val_v:.1f} tonnes/hectare", C_PURPLE),
        ("Minimum Expected",  "کم از کم پیداوار",       f"{yld_min:.1f} t/ha",   f"{yld_min:.1f} t/ha",            C_MUTED),
        ("Maximum Expected",  "زیادہ سے زیادہ پیداوار", f"{yld_max:.1f} t/ha",   f"{yld_max:.1f} t/ha",            C_MUTED),
        ("Harvest Readiness", "کٹائی کی تیاری",         f"{harvest_pct:.0f}%",   harvest_s,                         harvest_c),
    ]
    story.append(_bilingual_table(
        yld_rows, [W*0.22, W*0.27, W*0.16, W*0.35],
        header_en="Item", header_ur="تفصیل"
    ))
    story.append(Spacer(1, 0.4*cm))

    # ── 5. SOIL CONDITION ──────────────────────────────────────────────────────
    story.append(_section_header("5. Soil Condition", "۵. مٹی کی حالت"))

    ph       = soil.get("soil_ph", 0)
    salinity = soil.get("salinity_ds_m", 0)
    org_mat  = soil.get("organic_matter_pct", 0)

    ph_s  = soil.get("ph_status", "Normal")
    sal_s = soil.get("salinity_status", "Normal")
    org_s = soil.get("organic_matter_status", "Normal")

    ph_ur  = "معمول کے مطابق" if "normal" in ph_s.lower() else "اوپر/نیچے"
    sal_ur = "معمول کے مطابق" if "normal" in sal_s.lower() else "زیادہ نمکیات"
    org_ur = "معمول کے مطابق" if "normal" in org_s.lower() else "کم غذائیت"

    soil_rows = [
        ("Soil Acidity (pH)", "مٹی کی تیزابیت",  f"{ph:.1f}",   ph_s,  _status_color(ph_s)),
        ("Salinity",          "نمکیات",            f"{salinity:.2f}", sal_s, _status_color(sal_s)),
        ("Soil Nutrients",    "مٹی کی غذائیت",    f"{org_mat:.1f}%", org_s, _status_color(org_s)),
    ]
    story.append(_bilingual_table(
        soil_rows, [W*0.25, W*0.25, W*0.15, W*0.35],
        header_en="Soil Factor", header_ur="مٹی کا عنصر"
    ))
    story.append(Spacer(1, 0.4*cm))

    # ── 6. FERTILIZER ZONES ────────────────────────────────────────────────────
    story.append(_section_header("6. Fertilizer Recommendation", "۶. کھاد کی سفارش"))

    zone     = vra.get("zone", "—")
    fert_rec = vra.get("fertiliser_recommendation", "—")
    vra_conf = vra.get("confidence", 0) * 100

    zone_ur_map = {"High": "زیادہ زرخیز", "Medium": "درمیانہ", "Low": "کم زرخیز"}
    zone_ur = zone_ur_map.get(zone, zone)

    fert_rows = [
        ("Fertility Zone",          "زرخیزی کا علاقہ", zone,     zone_ur,  _status_color(zone)),
        ("Fertilizer to Apply",     "کھاد کی ہدایت",   fert_rec, fert_rec, C_GREEN),
    ]
    story.append(_bilingual_table(
        fert_rows, [W*0.25, W*0.25, W*0.20, W*0.30],
        header_en="Item", header_ur="تفصیل"
    ))
    story.append(Spacer(1, 0.5*cm))

    # ── FOOTER ─────────────────────────────────────────────────────────────────
    story.append(HRFlowable(width="100%", thickness=1, color=C_BORDER))
    story.append(Spacer(1, 0.2*cm))
    footer_tbl = Table([[
        P("Generated by Virdexa · Satellite data via Google Earth Engine · "
          "For advisory use only. Consult your local agronomist.",
          S("ft", fontSize=7.5, fontName="Helvetica",
            textColor=C_MUTED, alignment=TA_LEFT, leading=11)),
        Paragraph(_ur("زرعی سنس — مشاورتی مقاصد کے لیے"),
                  ParagraphStyle("ftru", fontName=ur_font, fontSize=7.5,
                                 textColor=C_MUTED, alignment=TA_RIGHT,
                                 leading=11, wordWrap='RTL')),
    ]], colWidths=[W*0.60, W*0.40])
    footer_tbl.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "TOP")]))
    story.append(footer_tbl)

    doc.build(story)
    return buf.getvalue()
