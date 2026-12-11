"""Generate Virdexa architecture diagram for IEEE paper (Fig. 1)."""

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

plt.rcParams.update({
    'font.family': 'serif',
    'font.serif': ['DejaVu Serif', 'Times New Roman', 'serif'],
    'figure.facecolor': 'white',
    'savefig.facecolor': 'white',
})

fig, ax = plt.subplots(figsize=(10, 7.5))
ax.set_xlim(0, 10)
ax.set_ylim(0, 10)
ax.axis('off')

# ── colour palette ────────────────────────────────────────────────────────────
C_SAT    = '#1565C0'   # satellite — deep blue
C_GEE    = '#0288D1'   # GEE       — light blue
C_BE     = '#2E7D32'   # backend   — green
C_DB     = '#558B2F'   # database  — olive green
C_ML     = '#1B5E20'   # ML        — dark green
C_WX     = '#00695C'   # weather   — teal
C_MOB    = '#E65100'   # mobile    — orange
C_DT     = '#6A1B9A'   # desktop   — purple
C_ARROW  = '#37474F'   # arrows    — dark grey

def box(ax, x, y, w, h, label, sublabel=None, color='#1565C0',
        fontsize=9, sublabel_size=7.5, radius=0.12):
    fancy = FancyBboxPatch((x - w/2, y - h/2), w, h,
                           boxstyle=f'round,pad=0.05,rounding_size={radius}',
                           linewidth=1.2,
                           edgecolor='white',
                           facecolor=color,
                           zorder=3)
    ax.add_patch(fancy)
    ty = y + (0.13 if sublabel else 0)
    ax.text(x, ty, label, ha='center', va='center',
            fontsize=fontsize, fontweight='bold', color='white', zorder=4)
    if sublabel:
        ax.text(x, y - 0.22, sublabel, ha='center', va='center',
                fontsize=sublabel_size, color='#ECEFF1', zorder=4, style='italic')

def arrow(ax, x1, y1, x2, y2, label=None):
    ax.annotate('', xy=(x2, y2), xytext=(x1, y1),
                arrowprops=dict(arrowstyle='->', color=C_ARROW,
                                lw=1.8, connectionstyle='arc3,rad=0.0'),
                zorder=2)
    if label:
        mx, my = (x1 + x2) / 2, (y1 + y2) / 2
        ax.text(mx + 0.12, my, label, fontsize=6.5, color=C_ARROW,
                ha='left', va='center', style='italic')

def bracket_arrow(ax, x1, y1, x2, y2, color=C_ARROW):
    """Elbow arrow for side branches."""
    ax.annotate('', xy=(x2, y2), xytext=(x1, y1),
                arrowprops=dict(arrowstyle='->', color=color,
                                lw=1.8, connectionstyle='angle,angleA=0,angleB=90'),
                zorder=2)

# ── Tier labels ───────────────────────────────────────────────────────────────
def tier_label(ax, y, text):
    ax.text(0.28, y, text, fontsize=6.8, color='#78909C',
            ha='center', va='center', rotation=90,
            fontstyle='italic')

# ── Row positions (y) ─────────────────────────────────────────────────────────
Y_SAT  = 9.0
Y_GEE  = 7.2
Y_BE   = 5.2
Y_DB   = 3.5   # sub-row within backend
Y_ML   = 3.5
Y_WX   = 3.5
Y_CLI  = 1.4

# ── Satellite sources ─────────────────────────────────────────────────────────
box(ax, 3.2, Y_SAT, 2.2, 0.72, 'Sentinel-2',
    '10 m · 5-day revisit', color=C_SAT, fontsize=8.5)
box(ax, 6.8, Y_SAT, 2.2, 0.72, 'Landsat-8',
    '30 m · 16-day revisit', color=C_SAT, fontsize=8.5)

# arrows from both satellites down to GEE
arrow(ax, 3.2, Y_SAT - 0.36, 3.2, Y_GEE + 0.42)
arrow(ax, 6.8, Y_SAT - 0.36, 6.8, Y_GEE + 0.42)

# ── GEE pipeline ──────────────────────────────────────────────────────────────
box(ax, 5.0, Y_GEE, 5.8, 0.82,
    'Google Earth Engine Pipeline',
    'Cloud masking · NDVI · EVI · NDWI · NDRE · LAI · BSI',
    color=C_GEE, fontsize=9)

arrow(ax, 5.0, Y_GEE - 0.41, 5.0, Y_BE + 0.52)

# ── Backend ───────────────────────────────────────────────────────────────────
box(ax, 5.0, Y_BE, 5.8, 1.02,
    'FastAPI Backend — Google Cloud Run',
    'JWT Auth · RESTful API · HTTPS · Auto-scale to zero',
    color=C_BE, fontsize=9)

# ── Sub-components inside backend (below backend box) ────────────────────────
box(ax, 2.6, Y_DB, 1.75, 0.68,
    'PostgreSQL',
    '+ PostGIS 3', color=C_DB, fontsize=7.5, sublabel_size=6.8)
box(ax, 5.0, Y_ML, 1.75, 0.68,
    '5 ML Models',
    'RF · XGB · GB', color=C_ML, fontsize=7.5, sublabel_size=6.8)
box(ax, 7.4, Y_WX, 1.75, 0.68,
    'Open-Meteo',
    '7-day forecast', color=C_WX, fontsize=7.5, sublabel_size=6.8)

# dashed connectors from backend to sub-boxes
for xs in [2.6, 5.0, 7.4]:
    ax.plot([xs, xs], [Y_BE - 0.51, Y_DB + 0.34],
            color='white', lw=1.2, linestyle='--', zorder=2, alpha=0.7)

# ── Arrow down to clients ─────────────────────────────────────────────────────
arrow(ax, 5.0, Y_DB - 0.34, 5.0, Y_CLI + 0.48)

# ── Client tier ───────────────────────────────────────────────────────────────
box(ax, 2.9, Y_CLI, 2.6, 0.88,
    'Flutter Mobile',
    'Android · iOS · share-sheet PDF',
    color=C_MOB, fontsize=8.5)
box(ax, 7.1, Y_CLI, 2.6, 0.88,
    'PyQt6 Desktop',
    'English / Urdu · PDF export',
    color=C_DT, fontsize=8.5)

bracket_arrow(ax, 5.0, Y_CLI + 0.48, 2.9, Y_CLI + 0.44, color=C_MOB)
bracket_arrow(ax, 5.0, Y_CLI + 0.48, 7.1, Y_CLI + 0.44, color=C_DT)

# ── Tier labels on left margin ────────────────────────────────────────────────
tier_label(ax, Y_SAT,  'Data Sources')
tier_label(ax, Y_GEE,  'Ingestion')
tier_label(ax, Y_BE,   'Backend')
tier_label(ax, Y_DB,   'Services')
tier_label(ax, Y_CLI,  'Clients')

# ── Legend ────────────────────────────────────────────────────────────────────
legend_items = [
    mpatches.Patch(color=C_SAT, label='Satellite'),
    mpatches.Patch(color=C_GEE, label='GEE Pipeline'),
    mpatches.Patch(color=C_BE,  label='Cloud Run Backend'),
    mpatches.Patch(color=C_DB,  label='Database'),
    mpatches.Patch(color=C_ML,  label='ML Inference'),
    mpatches.Patch(color=C_WX,  label='Weather API'),
    mpatches.Patch(color=C_MOB, label='Mobile App'),
    mpatches.Patch(color=C_DT,  label='Desktop App'),
]
ax.legend(handles=legend_items, loc='lower left', bbox_to_anchor=(0.0, 0.0),
          fontsize=7, ncol=4, framealpha=0.85, edgecolor='#B0BEC5',
          handlelength=1.0, handleheight=0.9, borderpad=0.6)

plt.tight_layout(pad=0.3)
for ext in ['png', 'pdf']:
    out = f'fig1_architecture.{ext}'
    plt.savefig(out, dpi=300, bbox_inches='tight')
    print(f'Saved: {out}')
plt.close()
print('Done.')
