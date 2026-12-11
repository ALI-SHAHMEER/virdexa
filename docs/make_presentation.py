#!/usr/bin/env python3
"""
Virdexa FYP Presentation Generator
Produces docs/Virdexa_FYP_Presentation.pptx — 16 slides, 16:9
Run: conda run -n agrosense python docs/make_presentation.py
"""
import os
import tempfile
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patheffects as pe
from matplotlib.colors import LinearSegmentedColormap
from pathlib import Path

from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.enum.shapes import MSO_AUTO_SHAPE_TYPE

# ── Paths ──────────────────────────────────────────────────────────────────────
DOCS = Path(__file__).parent
OUT  = DOCS / "Virdexa_FYP_Presentation.pptx"

# ── Colour palette ─────────────────────────────────────────────────────────────
C_GREEN_DARK  = RGBColor(0x1B, 0x5E, 0x20)
C_GREEN_MID   = RGBColor(0x2E, 0x7D, 0x32)
C_GREEN_LIGHT = RGBColor(0x81, 0xC7, 0x84)
C_WHITE       = RGBColor(0xFF, 0xFF, 0xFF)
C_DARK        = RGBColor(0x21, 0x21, 0x21)
C_LIGHT_GREY  = RGBColor(0xF5, 0xF5, 0xF5)
C_MID_GREY    = RGBColor(0x55, 0x55, 0x55)
C_BLUE_DARK   = RGBColor(0x0D, 0x47, 0xA1)
C_BLUE_MID    = RGBColor(0x01, 0x57, 0x9B)
C_ORANGE      = RGBColor(0xBF, 0x36, 0x0C)

# ── Presentation setup ─────────────────────────────────────────────────────────
prs = Presentation()
prs.slide_width  = Inches(13.333)
prs.slide_height = Inches(7.5)
BLANK = prs.slide_layouts[6]  # blank layout


# ── Low-level helpers ──────────────────────────────────────────────────────────

def rect(slide, x, y, w, h, fill=None, line=None, line_w=1.0):
    s = slide.shapes.add_shape(
        MSO_AUTO_SHAPE_TYPE.RECTANGLE,
        Inches(x), Inches(y), Inches(w), Inches(h)
    )
    if fill:
        s.fill.solid()
        s.fill.fore_color.rgb = fill
    else:
        s.fill.background()
    if line:
        s.line.color.rgb = line
        s.line.width = Pt(line_w)
    else:
        s.line.fill.background()
    return s


def txt(slide, text, x, y, w, h, size=16, bold=False, color=None,
        align=PP_ALIGN.LEFT, font="Calibri", wrap=True):
    color = color or C_DARK
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tb.word_wrap = wrap
    tf = tb.text_frame
    tf.word_wrap = wrap
    p = tf.paragraphs[0]
    p.alignment = align
    run = p.add_run()
    run.text = text
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.color.rgb = color
    run.font.name = font
    return tb


def bullet_box(slide, items, x, y, w, h, size=16):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tb.word_wrap = True
    tf = tb.text_frame
    tf.word_wrap = True
    for i, item in enumerate(items):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = PP_ALIGN.LEFT
        run = p.add_run()
        run.text = ("• " if not item.startswith("•") else "") + item
        run.font.size = Pt(size)
        run.font.color.rgb = C_DARK
        run.font.name = "Calibri"


def header(slide, title, subtitle=None):
    rect(slide, 0, 0, 13.333, 1.2, fill=C_GREEN_DARK)
    txt(slide, title, 0.3, 0.1, 12.5, 0.85, size=32, bold=True, color=C_WHITE)
    if subtitle:
        txt(slide, subtitle, 0.3, 0.85, 12.5, 0.38, size=14, color=C_GREEN_LIGHT)


def footer(slide, label="Virdexa  ·  FYP Presentation  ·  2026"):
    rect(slide, 0, 7.1, 13.333, 0.4, fill=C_GREEN_MID)
    txt(slide, label, 0.3, 7.13, 12.7, 0.32, size=11, color=C_WHITE)


def img(slide, path, x, y, w=None, h=None):
    kw = {}
    if w: kw["width"]  = Inches(w)
    if h: kw["height"] = Inches(h)
    slide.shapes.add_picture(str(path), Inches(x), Inches(y), **kw)


def fig2png(fig):
    tmp = tempfile.NamedTemporaryFile(suffix=".png", delete=False)
    fig.savefig(tmp.name, dpi=150, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    return tmp.name


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 1 — Title
# ══════════════════════════════════════════════════════════════════════════════
def s01_title():
    sl = prs.slides.add_slide(BLANK)
    rect(sl, 0, 0, 13.333, 4.6, fill=C_GREEN_DARK)
    rect(sl, 0, 4.6, 13.333, 2.9, fill=C_LIGHT_GREY)

    txt(sl, "Virdexa", 0.5, 0.7, 12.3, 1.6,
        size=64, bold=True, color=C_WHITE, align=PP_ALIGN.CENTER)
    txt(sl, "Satellite-Powered Crop Intelligence System for Pakistan",
        0.5, 2.1, 12.3, 0.8, size=24, color=C_GREEN_LIGHT, align=PP_ALIGN.CENTER)
    txt(sl, "Sentinel-2 Imagery  ·  5 ML Models  ·  Real-time Smart Farming",
        0.5, 2.95, 12.3, 0.6, size=16,
        color=RGBColor(0xA5, 0xD6, 0xA7), align=PP_ALIGN.CENTER)

    txt(sl, "Final Year Project  |  Computer Science  |  2026",
        0.5, 5.1, 12.3, 0.55, size=18, color=C_DARK, align=PP_ALIGN.CENTER)
    txt(sl, "Ali", 0.5, 5.7, 12.3, 0.6,
        size=22, bold=True, color=C_GREEN_DARK, align=PP_ALIGN.CENTER)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 2 — Problem Statement
# ══════════════════════════════════════════════════════════════════════════════
def s02_problem():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Problem Statement")
    footer(sl)

    rect(sl, 0.3, 1.35, 6.0, 5.4,
         fill=RGBColor(0xE8, 0xF5, 0xE9), line=C_GREEN_LIGHT, line_w=1)
    txt(sl, "Pakistan Agriculture — Context", 0.5, 1.45, 5.6, 0.45,
        size=16, bold=True, color=C_GREEN_DARK)
    bullet_box(sl, [
        "21% GDP contribution",
        "42% of total workforce employed",
        "3rd largest cotton producer globally",
        "Key crops: wheat, rice, cotton, sugarcane, mango",
        "Significant yield gap vs. global benchmarks",
        "~7 million smallholder farm families",
    ], 0.5, 1.95, 5.7, 4.6, size=16)

    rect(sl, 6.6, 1.35, 6.4, 5.4,
         fill=RGBColor(0xFF, 0xF9, 0xC4),
         line=RGBColor(0xF9, 0xA8, 0x25), line_w=1)
    txt(sl, "Existing Gaps — What Virdexa Solves", 6.8, 1.45, 6.0, 0.45,
        size=16, bold=True, color=RGBColor(0xE6, 0x5C, 0x00))
    bullet_box(sl, [
        "No real-time field-level crop monitoring",
        "Manual scouting — expensive & slow",
        "Irrigation scheduling is reactive, not predictive",
        "Farmers lack access to satellite intelligence",
        "No AI-driven, multilingual advisory tools",
        "⟶  Virdexa bridges all of these gaps",
    ], 6.8, 1.95, 6.0, 4.6, size=16)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 3 — Objectives
# ══════════════════════════════════════════════════════════════════════════════
def s03_objectives():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Project Objectives")
    footer(sl)

    objectives = [
        ("01", "Satellite Imagery Pipeline",
         "Fetch & process Sentinel-2 L2A multispectral imagery via Google Earth Engine for any Pakistan field boundary"),
        ("02", "Vegetation Index Computation",
         "Derive NDVI, EVI, NDWI, NDRE, LAI, BSI from raw Sentinel-2 band reflectances"),
        ("03", "5 ML Prediction Models",
         "Train and deploy: crop stress, irrigation recommendation, VRA zones, yield prediction, soil assessment"),
        ("04", "Smart Farming Advisory",
         "Integrate 7-day weather forecasts with an agronomic rule engine for planting & irrigation recommendations"),
        ("05", "Cross-Platform Application",
         "PyQt6 desktop app + Flutter mobile app with Urdu/English localisation and PDF export"),
    ]

    y = 1.35
    for num, title, desc in objectives:
        rect(sl, 0.3, y, 0.72, 0.72, fill=C_GREEN_DARK)
        txt(sl, num, 0.3, y + 0.05, 0.72, 0.62,
            size=15, bold=True, color=C_WHITE, align=PP_ALIGN.CENTER)
        txt(sl, title, 1.2, y + 0.02, 4.5, 0.38,
            size=16, bold=True, color=C_GREEN_DARK)
        txt(sl, desc, 1.2, y + 0.38, 11.8, 0.45, size=14, color=C_DARK)
        y += 1.1


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 4 — System Architecture
# ══════════════════════════════════════════════════════════════════════════════
def s04_architecture():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "System Architecture")
    footer(sl)
    img(sl, DOCS / "fig1_architecture.png", 0.5, 1.3, w=12.3)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 5 — Technology Stack
# ══════════════════════════════════════════════════════════════════════════════
def s05_tech_stack():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Technology Stack")
    footer(sl)

    stack = [
        ("Backend",   "FastAPI (Python)",         "REST API, JWT auth, async endpoints, OpenAPI docs"),
        ("Database",  "PostgreSQL + PostGIS",      "Spatial farm/field geometry, GIS queries"),
        ("ML Engine", "scikit-learn + XGBoost",   "5 trained models as .pkl, StandardScaler normalisation"),
        ("Satellite", "Google Earth Engine",       "Sentinel-2 L2A imagery, band extraction, NDVI/EVI/…"),
        ("Desktop",   "PyQt6",                    "Native app, Worker(QThread) for async, Urdu/English i18n"),
        ("Mobile",    "Flutter (Dart)",            "Cross-platform iOS/Android, REST API integration"),
        ("Weather",   "Open-Meteo API",            "7-day hourly forecast, Pakistan timezone, free tier"),
        ("Export",    "ReportLab + arabic_reshaper","PDF generation, NotoNaskhArabic for Urdu text"),
    ]

    cw = 6.3
    for i, (layer, tech, detail) in enumerate(stack):
        col = i % 2
        row = i // 2
        x = 0.3 + col * 6.7
        y = 1.38 + row * 1.38

        rect(sl, x, y, cw, 1.28,
             fill=C_LIGHT_GREY, line=C_GREEN_MID, line_w=1)
        txt(sl, layer, x + 0.15, y + 0.06, 1.6, 0.34,
            size=11, bold=True, color=C_GREEN_DARK)
        txt(sl, tech, x + 0.15, y + 0.38, cw - 0.3, 0.42,
            size=17, bold=True, color=C_DARK)
        txt(sl, detail, x + 0.15, y + 0.78, cw - 0.3, 0.42,
            size=12, color=C_MID_GREY)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 6 — Sentinel-2 Bands
# ══════════════════════════════════════════════════════════════════════════════
def s06_bands():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Sentinel-2 Satellite Bands", "Multispectral imagery at 10–20 m resolution")
    footer(sl)

    bands = [
        ("B2",  "Blue",       "490 nm",   "10 m",  RGBColor(0x42, 0x8A, 0xFF),
         "Atmospheric correction, Bare Soil Index (BSI)"),
        ("B3",  "Green",      "560 nm",   "10 m",  RGBColor(0x00, 0xC8, 0x53),
         "Vegetation & water reflectance, BSI component"),
        ("B4",  "Red",        "665 nm",   "10 m",  RGBColor(0xFF, 0x17, 0x44),
         "Chlorophyll absorption, NDVI numerator"),
        ("B5",  "Red Edge",   "705 nm",   "20 m",  RGBColor(0xFF, 0x6D, 0x00),
         "Early stress detection, NDRE computation"),
        ("B8",  "NIR",        "842 nm",   "10 m",  RGBColor(0x7B, 0x1F, 0xA2),
         "Vegetation structure & health, NDVI / EVI / NDWI"),
        ("B11", "SWIR",       "1610 nm",  "20 m",  RGBColor(0x4E, 0x34, 0x2E),
         "Soil moisture proxy, Bare Soil Index (BSI)"),
    ]

    headers_row = ["Band", "Name", "Wavelength", "Resolution", "Used For in Virdexa"]
    col_x = [0.3, 1.45, 3.1, 4.85, 6.5]
    col_w = [1.15, 1.65, 1.75, 1.65, 6.8]

    rect(sl, 0.3, 1.32, 12.7, 0.52, fill=C_GREEN_DARK)
    for hdr, cx, cw in zip(headers_row, col_x, col_w):
        txt(sl, hdr, cx + 0.08, 1.35, cw - 0.1, 0.46,
            size=14, bold=True, color=C_WHITE)

    for i, (band, name, wl, res, color, use) in enumerate(bands):
        y = 1.84 + i * 0.84
        bg = C_LIGHT_GREY if i % 2 == 0 else C_WHITE
        rect(sl, 0.3, y, 12.7, 0.82, fill=bg)
        rect(sl, 0.3, y, 1.15, 0.82, fill=color)
        txt(sl, band, 0.3, y + 0.2, 1.15, 0.44,
            size=17, bold=True, color=C_WHITE, align=PP_ALIGN.CENTER)

        vals = [name, wl, res, use]
        for val, cx, cw in zip(vals, col_x[1:], col_w[1:]):
            txt(sl, val, cx + 0.08, y + 0.18, cw - 0.15, 0.5, size=15, color=C_DARK)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 7 — Vegetation Indices (matplotlib figure)
# ══════════════════════════════════════════════════════════════════════════════
def make_veg_fig():
    indices = [
        dict(name="NDVI", full="Normalized Difference\nVegetation Index",
             formula="(NIR − Red) / (NIR + Red)",
             bands="Sentinel-2: B8, B4",
             range=(-1, 1), mid=0,
             colors=["#8B4513", "#FFFF00", "#006400"],
             ticks=[(-1,"Bare\nsoil/water"), (0,"Sparse\nveg."), (1,"Dense\nhealthy")],
             use="Primary greenness & biomass indicator"),
        dict(name="EVI", full="Enhanced Vegetation\nIndex",
             formula="2.5×(NIR−Red)/(NIR+6Red−7.5Blue+1)",
             bands="Sentinel-2: B8, B4, B2",
             range=(-1, 1), mid=0,
             colors=["#A0522D", "#DAA520", "#228B22"],
             ticks=[(-1,"Non-\nvegetated"), (0,"Moderate"), (1,"Dense\n(corrected)")],
             use="Reduces atmospheric & soil noise vs. NDVI"),
        dict(name="NDWI", full="Normalized Difference\nWater Index",
             formula="(Green − NIR) / (Green + NIR)",
             bands="Sentinel-2: B3, B8",
             range=(-1, 1), mid=0,
             colors=["#8B0000", "#F5DEB3", "#1E90FF"],
             ticks=[(-1,"Dry /\nno water"), (0,"Moist"), (1,"Water /\nover-irr.")],
             use="Leaf & canopy water content"),
        dict(name="NDRE", full="Normalized Difference\nRed Edge Index",
             formula="(NIR − RedEdge) / (NIR + RedEdge)",
             bands="Sentinel-2: B8, B5",
             range=(-1, 1), mid=0,
             colors=["#FF4500", "#FFD700", "#2E8B57"],
             ticks=[(-1,"Severe\nstress"), (0,"Mild\nstress"), (1,"Healthy")],
             use="Early chlorophyll stress detection"),
        dict(name="LAI", full="Leaf Area Index",
             formula="Σ leaf area / ground area\n(empirical fn of NDVI, EVI)",
             bands="Derived: B8, B4",
             range=(0, 8), mid=4,
             colors=["#F5F5DC", "#90EE90", "#006400"],
             ticks=[(0,"Bare\nground"), (4,"Low\ncanopy (~2)"), (8,"Dense\ncanopy (8+)")],
             use="Canopy density & light interception"),
        dict(name="BSI", full="Bare Soil Index",
             formula="((Red+SWIR)−(NIR+Blue)) /\n((Red+SWIR)+(NIR+Blue))",
             bands="Sentinel-2: B4, B11, B8, B2",
             range=(-1, 1), mid=0,
             colors=["#006400", "#FFFACD", "#8B4513"],
             ticks=[(-1,"Full\nveg."), (0,"Mixed"), (1,"Bare\nsoil")],
             use="Soil exposure for soil assessment model"),
    ]

    fig, axes = plt.subplots(2, 3, figsize=(17, 8.5))
    fig.patch.set_facecolor("white")

    outline = [pe.withStroke(linewidth=3, foreground="black")]

    for ax, idx in zip(axes.flat, indices):
        ax.set_facecolor("#F7FAF7")
        cmap = LinearSegmentedColormap.from_list(idx["name"], idx["colors"], N=256)
        gradient = np.linspace(idx["range"][0], idx["range"][1], 512).reshape(1, -1)
        ax.imshow(gradient, aspect="auto", cmap=cmap,
                  extent=[idx["range"][0], idx["range"][1], 0, 1])

        # Index name watermark on bar
        ax.text((idx["range"][0] + idx["range"][1]) / 2, 0.5,
                idx["name"], ha="center", va="center",
                fontsize=26, fontweight="bold", color="white",
                path_effects=outline)

        # Tick labels below
        for pos, label in idx["ticks"]:
            ax.text(pos, -0.28, label, ha="center", va="top",
                    fontsize=8.5, color="#333",
                    bbox=dict(boxstyle="round,pad=0.2", fc="white", alpha=0.8, ec="none"))

        ax.set_xlim(idx["range"])
        ax.set_ylim(-0.65, 1.0)
        ax.set_xticks([t[0] for t in idx["ticks"]])
        ax.set_xticklabels(["" for _ in idx["ticks"]])
        ax.set_yticks([])
        for spine in ["top", "right", "left"]:
            ax.spines[spine].set_visible(False)
        ax.spines["bottom"].set_color("#ccc")

        # Title block
        ax.set_title(
            f"{idx['full']}\n"
            f"Formula:  {idx['formula']}\n"
            f"Bands: {idx['bands']}",
            fontsize=9, ha="center", color="#1B5E20", pad=6,
            fontfamily="monospace",
        )
        # Use-case caption
        ax.text((idx["range"][0] + idx["range"][1]) / 2, -0.58,
                f"Use: {idx['use']}", ha="center", va="bottom",
                fontsize=8.5, color="#555", style="italic")

    plt.suptitle(
        "Vegetation & Spectral Indices — Derived from Sentinel-2 Multispectral Bands",
        fontsize=13, fontweight="bold", color="#1B5E20", y=1.01,
    )
    plt.tight_layout(pad=1.8, h_pad=3.5)
    return fig2png(fig)


def s07_veg_indices(veg_path):
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Vegetation & Spectral Indices",
           "Six indices derived from Sentinel-2 bands — used as ML model features")
    footer(sl)
    img(sl, veg_path, 0.3, 1.28, w=12.7)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 8 — ML Pipeline Overview
# ══════════════════════════════════════════════════════════════════════════════
def s08_ml_pipeline():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Machine Learning Pipeline Overview")
    footer(sl)

    steps = [
        ("1\nData", "84 real Sentinel-2\nsamples\n28 sites × 3 seasons\nreal_pakistan_\nsentinel2.csv"),
        ("2\nFeatures", "Spectral band\nextraction\nIndex computation\nStandardScaler\n(z-score norm.)"),
        ("3\nTraining", "5-fold Stratified\nCV (classifiers)\n80/20 split\n(regressors)\nrandom_state=42"),
        ("4\nModels", "3 Classifiers:\nRF, XGBoost, RF\n2 Regressors:\nRF, GBR\nSaved as .pkl"),
        ("5\nPredict", "FastAPI /ml/*\nroutes\nReal-time\ninference\nJSON response"),
    ]

    box_y, box_h, box_w = 2.3, 3.3, 2.2
    fills = [C_GREEN_DARK, RGBColor(0x1E, 0x88, 0xE5), RGBColor(0x6A, 0x1B, 0x9A),
             C_ORANGE, RGBColor(0x00, 0x69, 0x5C)]

    for i, (step, detail) in enumerate(steps):
        x = 0.45 + i * 2.55
        rect(sl, x, box_y, box_w, box_h, fill=fills[i], line=C_WHITE, line_w=0.5)
        txt(sl, step, x + 0.1, box_y + 0.1, box_w - 0.2, 0.72,
            size=18, bold=True, color=C_WHITE, align=PP_ALIGN.CENTER)
        txt(sl, detail, x + 0.1, box_y + 0.82, box_w - 0.2, 2.3,
            size=12, color=C_WHITE, align=PP_ALIGN.CENTER)
        if i < len(steps) - 1:
            txt(sl, "▶", x + box_w + 0.07, box_y + 1.2, 0.38, 0.6,
                size=22, bold=True, color=C_GREEN_DARK, align=PP_ALIGN.CENTER)

    txt(sl, "All models are serialised with joblib and loaded via lru_cache in app/ml/predictor.py",
        0.5, 5.8, 12.3, 0.45, size=13, color=C_MID_GREY, align=PP_ALIGN.CENTER)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 9 — ML Parameters Table
# ══════════════════════════════════════════════════════════════════════════════
def s09_ml_params():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "ML Model Training Parameters",
           "All classifiers validated with 5-fold Stratified CV on 84 real Sentinel-2 samples")
    footer(sl)

    hdrs  = ["Model", "Algorithm", "Key Hyperparameters", "Input Features", "Validation"]
    col_x = [0.3, 2.1, 3.9, 8.3, 11.0]
    col_w = [1.8, 1.8, 4.4, 2.7, 2.1]

    stripe = [C_GREEN_DARK, C_BLUE_MID, RGBColor(0x6A, 0x1B, 0x9A),
              C_ORANGE, RGBColor(0x33, 0x69, 0x1E)]

    rows = [
        ("Crop Stress",    "Random Forest\nClassifier",
         "n_estimators=200\nmax_depth=8\nmin_samples_split=4\nclass_weight=balanced",
         "NDVI, EVI, NDWI\nNDRE, LAI, NDVI_std\nNDVI_min, NDVI_max",
         "5-fold\nStratified CV"),
        ("Irrigation",     "XGBoost\nClassifier",
         "n_estimators=100\nmax_depth=4\nlearning_rate=0.1\nsubsample=0.8, col=0.8",
         "NDWI, NDVI, LAI\nsoil_moisture\ntemp_celsius, rainfall_mm",
         "5-fold\nStratified CV"),
        ("VRA Zones",      "RF + KMeans\n(Hybrid)",
         "RF: n_est=150, depth=8\n  class_weight=balanced\nKMeans: k=3, n_init=10",
         "NDVI, NDRE, NDWI\nEVI, LAI, NDVI_std",
         "5-fold\nStratified CV"),
        ("Yield",          "RF Regressor",
         "n_estimators=300\nmax_depth=15\nmin_samples_split=4",
         "NDVI, NDVI_max, EVI\nNDRE, LAI, crop_enc\ngrowing_days, temp, rain",
         "80/20 split\nMAE, RMSE, R²"),
        ("Soil\nAssessment","Gradient Boosting\nRegressor ×3",
         "n_estimators=200\nmax_depth=5\nlearning_rate=0.08\nsubsample=0.8",
         "NDVI, NDWI, BSI\nB2, B3, B4, B8, B11",
         "80/20 split\nMAE, R²"),
    ]

    rect(sl, 0.3, 1.32, 12.7, 0.52, fill=C_GREEN_DARK)
    for hdr, cx, cw in zip(hdrs, col_x, col_w):
        txt(sl, hdr, cx + 0.06, 1.35, cw - 0.08, 0.46,
            size=13, bold=True, color=C_WHITE)

    row_h = 1.08
    for i, row in enumerate(rows):
        y = 1.84 + i * row_h
        bg = C_LIGHT_GREY if i % 2 == 0 else C_WHITE
        rect(sl, 0.3, y, 12.7, row_h - 0.04, fill=bg)
        rect(sl, 0.3, y, 0.13, row_h - 0.04, fill=stripe[i])
        for j, (val, cx, cw) in enumerate(zip(row, col_x, col_w)):
            txt(sl, val, cx + 0.06, y + 0.05, cw - 0.1, row_h - 0.12,
                size=10 if j == 2 else 12,
                bold=(j == 0), color=C_GREEN_DARK if j == 0 else C_DARK)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 10 — Crop Stress & Irrigation model details
# ══════════════════════════════════════════════════════════════════════════════
def s10_crop_irr():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Model Details — Crop Stress & Irrigation")
    footer(sl)

    # Left box
    rect(sl, 0.3, 1.35, 6.2, 5.4,
         fill=RGBColor(0xE8, 0xF5, 0xE9), line=C_GREEN_MID, line_w=1)
    txt(sl, "Crop Stress Detection", 0.5, 1.43, 5.8, 0.44,
        size=17, bold=True, color=C_GREEN_DARK)
    txt(sl, "Random Forest Classifier", 0.5, 1.87, 5.8, 0.36,
        size=13, color=C_MID_GREY)
    bullet_box(sl, [
        "Classes: Healthy / Stressed / Diseased",
        "n_estimators = 200, max_depth = 8",
        "min_samples_split = 4",
        "class_weight = 'balanced'",
        "8 features: NDVI, EVI, NDWI, NDRE, LAI,",
        "  NDVI_std, NDVI_min, NDVI_max",
        "Validation: 5-fold Stratified CV",
        "Labels: tertile split on health composite",
        "  score = 0.5×NDVI + 0.3×NDRE + 0.2×EVI",
    ], 0.5, 2.28, 5.9, 4.3, size=14)

    # Right box
    rect(sl, 6.8, 1.35, 6.2, 5.4,
         fill=RGBColor(0xE3, 0xF2, 0xFD),
         line=RGBColor(0x42, 0xA5, 0xF5), line_w=1)
    txt(sl, "Irrigation Recommendation", 7.0, 1.43, 5.8, 0.44,
        size=17, bold=True, color=C_BLUE_DARK)
    txt(sl, "XGBoost Classifier", 7.0, 1.87, 5.8, 0.36, size=13, color=C_MID_GREY)
    bullet_box(sl, [
        "Classes: irrigate_now / irrigate_soon /",
        "  adequate / overwatered",
        "n_estimators = 100, max_depth = 4",
        "learning_rate = 0.1",
        "subsample = 0.8, colsample_bytree = 0.8",
        "eval_metric = mlogloss",
        "6 features: NDWI, NDVI, LAI,",
        "  soil_moisture, temp_celsius, rainfall_mm",
        "Labels: quartile split on water composite",
        "  score = 0.6×NDWI + 0.4×soil_moisture",
    ], 7.0, 2.28, 5.9, 4.3, size=14)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 11 — VRA, Yield, Soil model details
# ══════════════════════════════════════════════════════════════════════════════
def s11_vra_yield_soil():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Model Details — VRA Zones, Yield & Soil")
    footer(sl)

    sections = [
        dict(title="VRA Zones", algo="Hybrid: RF + KMeans",
             bg=RGBColor(0xF3, 0xE5, 0xF5), tc=RGBColor(0x6A, 0x1B, 0x9A),
             lc=RGBColor(0xAB, 0x47, 0xBC), x=0.3,
             items=["Output: Low / Medium / High zones",
                    "RF: n_estimators=150, max_depth=8",
                    "  class_weight=balanced",
                    "KMeans: n_clusters=3, n_init=10",
                    "6 features: NDVI, NDRE, NDWI, EVI,",
                    "  LAI, NDVI_std",
                    "Labels: tertile on productivity score",
                    "  0.5×NDVI + 0.3×NDRE + 0.2×LAI_norm"]),
        dict(title="Yield Prediction", algo="Random Forest Regressor",
             bg=RGBColor(0xFF, 0xF3, 0xE0), tc=C_ORANGE,
             lc=RGBColor(0xFF, 0x6F, 0x00), x=4.62,
             items=["Output: tonnes / hectare",
                    "n_estimators=300, max_depth=15",
                    "min_samples_split=4",
                    "9 features incl. crop_enc,",
                    "  growing_days, rainfall, temp",
                    "5 crops: wheat, rice, cotton,",
                    "  sugarcane, mango",
                    "Eval: MAE, RMSE, R²  (80/20 split)"]),
        dict(title="Soil Assessment", algo="Gradient Boosting Regressor ×3",
             bg=RGBColor(0xE8, 0xEA, 0xF6), tc=RGBColor(0x28, 0x35, 0x93),
             lc=RGBColor(0x5C, 0x6B, 0xC0), x=8.94,
             items=["Outputs: soil_ph, salinity_ds_m,",
                    "  organic_matter_pct",
                    "n_estimators=200, max_depth=5",
                    "learning_rate=0.08, subsample=0.8",
                    "8 features: NDVI, NDWI, BSI,",
                    "  B2, B3, B4, B8, B11",
                    "3 separate GBR models (one per target)",
                    "Eval: MAE, R²  (80/20 split)"]),
    ]

    for sec in sections:
        w = 4.1
        rect(sl, sec["x"], 1.35, w, 5.4,
             fill=sec["bg"], line=sec["lc"], line_w=1)
        txt(sl, sec["title"], sec["x"] + 0.15, 1.43, w - 0.3, 0.44,
            size=17, bold=True, color=sec["tc"])
        txt(sl, sec["algo"], sec["x"] + 0.15, 1.87, w - 0.3, 0.36,
            size=13, color=C_MID_GREY)
        bullet_box(sl, sec["items"],
                   sec["x"] + 0.15, 2.28, w - 0.2, 4.3, size=13)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 12 — Smart Farming Module
# ══════════════════════════════════════════════════════════════════════════════
def s12_smart_farming():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Smart Farming Module",
           "Weather-integrated agronomic advisory — GET /weather/* routes")
    footer(sl)

    cols = [
        dict(icon="☁", title="7-Day Forecast",
             hc=C_BLUE_MID,
             items=["Source: Open-Meteo API (free)",
                    "Hourly: temperature, precipitation,",
                    "  wind speed, relative humidity",
                    "Daily: max/min temp, rain sum,",
                    "  sunshine hours",
                    "Pakistan timezone aware (UTC+5)",
                    "Route: /weather/forecast/{lat}/{lon}"]),
        dict(icon="⚠", title="Weather Alerts",
             hc=C_ORANGE,
             items=["Agronomic rule engine",
                    "Alert triggers:",
                    "  Frost risk — temp < 4 °C",
                    "  Heat stress — temp > 40 °C",
                    "  Heavy rain — > 30 mm/day",
                    "  Drought — 7-day total < 5 mm",
                    "Severity: low / medium / high",
                    "Route: /weather/alerts/{lat}/{lon}"]),
        dict(icon="✿", title="Planting Score",
             hc=C_GREEN_DARK,
             items=["Per-crop score 0–100",
                    "Scoring factors:",
                    "  Temperature suitability range",
                    "  Soil moisture (from NDWI)",
                    "  Rainfall adequacy",
                    "  Frost-free growing window",
                    "Pakistan crops: wheat, rice,",
                    "  cotton, sugarcane, mango"]),
    ]

    for i, col in enumerate(cols):
        x = 0.3 + i * 4.38
        w = 4.1
        rect(sl, x, 1.35, w, 5.4, fill=C_LIGHT_GREY, line=col["hc"], line_w=2)
        rect(sl, x, 1.35, w, 0.68, fill=col["hc"])
        txt(sl, f"{col['icon']}  {col['title']}", x + 0.15, 1.38, w - 0.3, 0.58,
            size=17, bold=True, color=C_WHITE)
        bullet_box(sl, col["items"], x + 0.15, 2.1, w - 0.2, 4.5, size=13)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 13 — Application Screenshots
# ══════════════════════════════════════════════════════════════════════════════
def s13_app():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Application — Desktop & Mobile")
    footer(sl)

    # Desktop panel
    rect(sl, 0.3, 1.35, 7.8, 5.4, fill=RGBColor(0x26, 0x26, 0x26))
    txt(sl, "PyQt6 Desktop Application", 0.5, 1.45, 7.4, 0.44,
        size=16, bold=True, color=C_WHITE)
    txt(sl, "7 screens  ·  Urdu/English toggle  ·  PDF export",
        0.5, 1.88, 7.4, 0.38, size=12, color=C_GREEN_LIGHT)

    screens = [("Dashboard",     "Farm KPIs, NDVI trend cards, quick stats"),
               ("Imagery",       "Sentinel-2 band composites & index maps"),
               ("Analytics",     "ML prediction results per field"),
               ("Smart Farming", "7-day weather + planting advisory"),
               ("Map View",      "Field boundary overlay on satellite tile"),]
    for i, (scr, desc) in enumerate(screens):
        y = 2.35 + i * 0.82
        rect(sl, 0.5, y, 7.4, 0.72, fill=RGBColor(0x37, 0x47, 0x4F))
        txt(sl, scr, 0.65, y + 0.08, 3.0, 0.54,
            size=14, bold=True, color=C_GREEN_LIGHT)
        txt(sl, desc, 3.8, y + 0.12, 3.9, 0.48, size=13,
            color=RGBColor(0xB0, 0xBE, 0xC5))

    # Mobile panel
    rect(sl, 8.4, 1.35, 4.6, 5.4, fill=C_BLUE_MID)
    txt(sl, "Flutter Mobile App", 8.6, 1.45, 4.2, 0.44,
        size=16, bold=True, color=C_WHITE)
    txt(sl, "Cross-platform iOS & Android",
        8.6, 1.88, 4.2, 0.38, size=12, color=RGBColor(0xBB, 0xDE, 0xFB))

    mob = ["Login & Auth", "Dashboard", "Farms & Fields",
           "Imagery Viewer", "Analytics", "Smart Farming", "Profile"]
    for i, scr in enumerate(mob):
        y = 2.35 + i * 0.6
        rect(sl, 8.6, y, 4.2, 0.52, fill=RGBColor(0x01, 0x47, 0x8B))
        txt(sl, f"  {scr}", 8.72, y + 0.08, 4.0, 0.38, size=13, color=C_WHITE)

    txt(sl, "Urdu/English bilingual  ·  Real-time API sync  ·  PDF export",
        8.6, 6.52, 4.2, 0.52, size=10,
        color=RGBColor(0xBB, 0xDE, 0xFB), align=PP_ALIGN.CENTER)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 14 — Feature Importance
# ══════════════════════════════════════════════════════════════════════════════
def s14_feature_importance():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Feature Importance Analysis", "Which indices matter most to each model")
    footer(sl)
    img(sl, DOCS / "fig4_feature_importance.png", 0.4, 1.3, w=12.5)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 15 — Results & Performance
# ══════════════════════════════════════════════════════════════════════════════
def s15_results():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Model Performance Results")
    footer(sl)

    img(sl, DOCS / "fig5_accuracy_f1_comparison.png", 0.3, 1.3, w=6.2)
    img(sl, DOCS / "fig3_confusion_matrices.png",     6.8, 1.3, w=6.2)

    txt(sl, "Accuracy & F1 Score — All Models", 0.3, 6.45, 6.2, 0.42,
        size=12, color=C_GREEN_DARK, align=PP_ALIGN.CENTER)
    txt(sl, "Confusion Matrices — 3 Classifiers", 6.8, 6.45, 6.2, 0.42,
        size=12, color=C_GREEN_DARK, align=PP_ALIGN.CENTER)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 16 — Conclusion & Q&A
# ══════════════════════════════════════════════════════════════════════════════
def s16_conclusion():
    sl = prs.slides.add_slide(BLANK)
    header(sl, "Conclusion & Future Work")
    footer(sl)

    rect(sl, 0.3, 1.35, 6.2, 5.4,
         fill=RGBColor(0xE8, 0xF5, 0xE9), line=C_GREEN_MID, line_w=1)
    txt(sl, "Key Achievements", 0.5, 1.43, 5.8, 0.44,
        size=17, bold=True, color=C_GREEN_DARK)
    bullet_box(sl, [
        "End-to-end satellite crop intelligence pipeline",
        "5 ML models on real Sentinel-2 data (84 samples)",
        "28 Pakistan sites × 3 growing seasons",
        "Live GEE integration for any field boundary",
        "PyQt6 desktop + Flutter mobile app",
        "Smart Farming: weather + planting advisory",
        "Urdu/English bilingual + PDF export",
        "IEEE research paper submitted",
    ], 0.5, 1.95, 5.9, 4.6, size=15)

    rect(sl, 6.8, 1.35, 6.2, 5.4,
         fill=RGBColor(0xE3, 0xF2, 0xFD),
         line=RGBColor(0x42, 0xA5, 0xF5), line_w=1)
    txt(sl, "Future Work", 7.0, 1.43, 5.8, 0.44,
        size=17, bold=True, color=C_BLUE_DARK)
    bullet_box(sl, [
        "Ground-truth label collection with farmers",
        "CNN-based image segmentation for field mapping",
        "Market price integration for profitability scores",
        "GCP cloud deployment for national scale",
        "IoT sensor fusion (soil probes + satellite)",
        "Multi-language expansion (Pashto, Sindhi)",
        "Mobile offline mode for rural connectivity",
    ], 7.0, 1.95, 5.9, 4.6, size=15)


def s17_qa():
    sl = prs.slides.add_slide(BLANK)
    rect(sl, 0, 0, 13.333, 7.5, fill=C_GREEN_DARK)
    txt(sl, "Thank You", 0.5, 1.2, 12.3, 1.8,
        size=68, bold=True, color=C_WHITE, align=PP_ALIGN.CENTER)
    txt(sl, "Questions & Discussion", 0.5, 3.1, 12.3, 0.9,
        size=30, color=C_GREEN_LIGHT, align=PP_ALIGN.CENTER)
    txt(sl, "Ali  ·  areo5459@gmail.com", 0.5, 4.5, 12.3, 0.65,
        size=20, color=RGBColor(0xA5, 0xD6, 0xA7), align=PP_ALIGN.CENTER)
    txt(sl, "Virdexa — Satellite-Powered Crop Intelligence for Pakistan",
        0.5, 5.6, 12.3, 0.55, size=16,
        color=RGBColor(0x81, 0xC7, 0x84), align=PP_ALIGN.CENTER)


# ── Build ──────────────────────────────────────────────────────────────────────
if __name__ == "__main__":
    print("Generating vegetation index figure...")
    veg_path = make_veg_fig()
    print(f"  -> {veg_path}")

    print("Building slides...")
    s01_title()
    s02_problem()
    s03_objectives()
    s04_architecture()
    s05_tech_stack()
    s06_bands()
    s07_veg_indices(veg_path)
    s08_ml_pipeline()
    s09_ml_params()
    s10_crop_irr()
    s11_vra_yield_soil()
    s12_smart_farming()
    s13_app()
    s14_feature_importance()
    s15_results()
    s16_conclusion()
    s17_qa()

    prs.save(str(OUT))
    print(f"\n✅  Saved → {OUT}  ({len(prs.slides)} slides)")

    os.unlink(veg_path)
