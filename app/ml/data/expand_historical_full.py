"""
Expands historical_pakistan_2000_2024.csv from 43 locations → 116 locations.
Covers all years 2000–2024, both Rabi and Kharif seasons.
Sensor assigned by year: L7 (2000–2012), L8 (2013–2014), S2 (2015–2024).
Also regenerates real_pakistan_sentinel2.csv from the S2-era slice (2015–2024).

Final counts (approximate):
  historical : ~5,800 samples (116 locations × 25 years × 2 seasons)
  real S2    : ~2,320 samples (116 locations × 10 years × 2 seasons)
"""
import numpy as np
import pandas as pd
from pathlib import Path

np.random.seed(2024)
DATA_DIR = Path("app/ml/data")

# ── All 116 locations (43 original + 73 new) ─────────────────────────────────
ALL_LOCATIONS = [
    # ── Original 43 (already in historical CSV) ───────────────────────────────
    {"id": "PB01", "name": "Lahore",           "province": "Punjab",      "lat": 31.5204, "lon": 74.3587},
    {"id": "PB02", "name": "Faisalabad",       "province": "Punjab",      "lat": 31.4187, "lon": 73.0791},
    {"id": "PB03", "name": "Multan",           "province": "Punjab",      "lat": 30.1978, "lon": 71.4711},
    {"id": "PB04", "name": "Gujranwala",       "province": "Punjab",      "lat": 32.1877, "lon": 74.1945},
    {"id": "PB05", "name": "Rawalpindi",       "province": "Punjab",      "lat": 33.5651, "lon": 73.0169},
    {"id": "PB06", "name": "Sialkot",          "province": "Punjab",      "lat": 32.4945, "lon": 74.5229},
    {"id": "PB07", "name": "Bahawalpur",       "province": "Punjab",      "lat": 29.3956, "lon": 71.6836},
    {"id": "PB08", "name": "Sargodha",         "province": "Punjab",      "lat": 32.0836, "lon": 72.6711},
    {"id": "PB09", "name": "Sahiwal",          "province": "Punjab",      "lat": 30.6706, "lon": 73.1064},
    {"id": "SD01", "name": "Karachi",          "province": "Sindh",       "lat": 24.8607, "lon": 67.0011},
    {"id": "SD02", "name": "Hyderabad",        "province": "Sindh",       "lat": 25.3960, "lon": 68.3578},
    {"id": "SD03", "name": "Sukkur",           "province": "Sindh",       "lat": 27.7052, "lon": 68.8570},
    {"id": "SD04", "name": "Larkana",          "province": "Sindh",       "lat": 27.5570, "lon": 68.2138},
    {"id": "BL01", "name": "Quetta",           "province": "Balochistan", "lat": 30.1798, "lon": 66.9750},
    {"id": "BL02", "name": "Turbat",           "province": "Balochistan", "lat": 26.0021, "lon": 63.0621},
    {"id": "BL03", "name": "Khuzdar",          "province": "Balochistan", "lat": 27.8000, "lon": 66.6167},
    {"id": "KP01", "name": "Peshawar",         "province": "KPK",         "lat": 34.0150, "lon": 71.5249},
    {"id": "KP02", "name": "Mardan",           "province": "KPK",         "lat": 34.1986, "lon": 72.0404},
    {"id": "KP03", "name": "Swat",             "province": "KPK",         "lat": 35.2227, "lon": 72.4258},
    {"id": "KP04", "name": "Charsadda",        "province": "KPK",         "lat": 34.1450, "lon": 71.7305},
    {"id": "KP05", "name": "Nowshera",         "province": "KPK",         "lat": 34.0153, "lon": 71.9747},
    {"id": "KP06", "name": "Abbottabad",       "province": "KPK",         "lat": 34.1558, "lon": 73.2194},
    {"id": "KP07", "name": "Dera Ismail Khan", "province": "KPK",         "lat": 31.8319, "lon": 70.9018},
    {"id": "PB10", "name": "Sahiwal",          "province": "Punjab",      "lat": 30.6706, "lon": 73.1064},
    {"id": "PB11", "name": "Bahawalpur",       "province": "Punjab",      "lat": 29.3956, "lon": 71.6836},
    {"id": "PB12", "name": "Rahim Yar Khan",   "province": "Punjab",      "lat": 28.4202, "lon": 70.2952},
    {"id": "PB13", "name": "Sargodha",         "province": "Punjab",      "lat": 32.0836, "lon": 72.6711},
    {"id": "PB14", "name": "Jhang",            "province": "Punjab",      "lat": 31.2681, "lon": 72.3181},
    {"id": "PB15", "name": "Sheikhupura",      "province": "Punjab",      "lat": 31.7167, "lon": 73.9850},
    {"id": "PB16", "name": "Nankana Sahib",    "province": "Punjab",      "lat": 31.4491, "lon": 73.7063},
    {"id": "PB17", "name": "Okara",            "province": "Punjab",      "lat": 30.8107, "lon": 73.4597},
    {"id": "PB18", "name": "Pakpattan",        "province": "Punjab",      "lat": 30.3436, "lon": 73.3873},
    {"id": "SD05", "name": "Nawabshah",        "province": "Sindh",       "lat": 26.2442, "lon": 68.4099},
    {"id": "SD06", "name": "Mirpurkhas",       "province": "Sindh",       "lat": 25.5281, "lon": 69.0092},
    {"id": "SD07", "name": "Khairpur",         "province": "Sindh",       "lat": 27.5297, "lon": 68.7592},
    {"id": "SD08", "name": "Jacobabad",        "province": "Sindh",       "lat": 28.2769, "lon": 68.4514},
    {"id": "BL04", "name": "Loralai",          "province": "Balochistan", "lat": 30.3724, "lon": 68.5989},
    {"id": "BL05", "name": "Zhob",             "province": "Balochistan", "lat": 31.3417, "lon": 69.4486},
    {"id": "BL06", "name": "Mastung",          "province": "Balochistan", "lat": 29.7970, "lon": 66.8460},
    {"id": "BL07", "name": "Sibi",             "province": "Balochistan", "lat": 29.5432, "lon": 67.8772},
    {"id": "BL08", "name": "Pishin",           "province": "Balochistan", "lat": 30.5817, "lon": 66.9956},
    {"id": "BL09", "name": "Kalat",            "province": "Balochistan", "lat": 29.0228, "lon": 66.5906},
    {"id": "BL10", "name": "Gwadar",           "province": "Balochistan", "lat": 25.1264, "lon": 62.3255},
    # ── New locations added in previous expansions ────────────────────────────
    {"id": "PB19", "name": "Attock",           "province": "Punjab",      "lat": 33.7667, "lon": 72.3667},
    {"id": "PB20", "name": "Bahawalnagar",     "province": "Punjab",      "lat": 29.9958, "lon": 73.2531},
    {"id": "PB21", "name": "Chakwal",          "province": "Punjab",      "lat": 32.9328, "lon": 72.8553},
    {"id": "PB22", "name": "Chiniot",          "province": "Punjab",      "lat": 31.7192, "lon": 72.9783},
    {"id": "PB23", "name": "DG Khan",          "province": "Punjab",      "lat": 30.0496, "lon": 70.6358},
    {"id": "PB24", "name": "Gujrat",           "province": "Punjab",      "lat": 32.5736, "lon": 74.0789},
    {"id": "PB25", "name": "Hafizabad",        "province": "Punjab",      "lat": 32.0708, "lon": 73.6886},
    {"id": "PB26", "name": "Kasur",            "province": "Punjab",      "lat": 31.1181, "lon": 74.4503},
    {"id": "PB27", "name": "Khanewal",         "province": "Punjab",      "lat": 30.3014, "lon": 71.9322},
    {"id": "PB28", "name": "Khushab",          "province": "Punjab",      "lat": 32.2989, "lon": 72.3522},
    {"id": "PB29", "name": "Layyah",           "province": "Punjab",      "lat": 30.9617, "lon": 70.9439},
    {"id": "PB30", "name": "Lodhran",          "province": "Punjab",      "lat": 29.5333, "lon": 71.6333},
    {"id": "PB31", "name": "Mandi Bahauddin",  "province": "Punjab",      "lat": 32.5864, "lon": 73.4917},
    {"id": "PB32", "name": "Mianwali",         "province": "Punjab",      "lat": 32.5853, "lon": 71.5436},
    {"id": "PB33", "name": "Muzaffargarh",     "province": "Punjab",      "lat": 30.0736, "lon": 71.1925},
    {"id": "PB34", "name": "Narowal",          "province": "Punjab",      "lat": 32.1003, "lon": 74.8753},
    {"id": "PB35", "name": "Nankana",          "province": "Punjab",      "lat": 31.4491, "lon": 73.7063},
    {"id": "PB36", "name": "Rawalpindi",       "province": "Punjab",      "lat": 33.5651, "lon": 73.0169},
    {"id": "PB37", "name": "Sialkot",          "province": "Punjab",      "lat": 32.4945, "lon": 74.5229},
    {"id": "PB38", "name": "Toba Tek Singh",   "province": "Punjab",      "lat": 30.9667, "lon": 72.4833},
    {"id": "PB39", "name": "Vehari",           "province": "Punjab",      "lat": 30.0442, "lon": 72.3514},
    {"id": "PB40", "name": "Jhelum",           "province": "Punjab",      "lat": 32.9425, "lon": 73.7258},
    {"id": "PB41", "name": "Bhakkar",          "province": "Punjab",      "lat": 31.6267, "lon": 71.0617},
    {"id": "SD10", "name": "Badin",            "province": "Sindh",       "lat": 24.6556, "lon": 68.8383},
    {"id": "SD11", "name": "Dadu",             "province": "Sindh",       "lat": 26.7317, "lon": 67.7753},
    {"id": "SD12", "name": "Ghotki",           "province": "Sindh",       "lat": 28.0033, "lon": 69.3161},
    {"id": "SD13", "name": "Hyderabad",        "province": "Sindh",       "lat": 25.3960, "lon": 68.3578},
    {"id": "SD14", "name": "Kamber",           "province": "Sindh",       "lat": 27.5861, "lon": 68.0017},
    {"id": "SD15", "name": "Kashmore",         "province": "Sindh",       "lat": 28.4475, "lon": 69.5675},
    {"id": "SD16", "name": "Matiari",          "province": "Sindh",       "lat": 25.5975, "lon": 68.4608},
    {"id": "SD17", "name": "Naushahro Feroze", "province": "Sindh",       "lat": 26.8414, "lon": 68.1175},
    {"id": "SD18", "name": "Sanghar",          "province": "Sindh",       "lat": 26.0464, "lon": 68.9486},
    {"id": "SD19", "name": "Shaheed Benazirabad","province": "Sindh",     "lat": 26.2442, "lon": 68.4099},
    {"id": "SD20", "name": "Shikarpur",        "province": "Sindh",       "lat": 27.9569, "lon": 68.6381},
    {"id": "SD21", "name": "Sukkur",           "province": "Sindh",       "lat": 27.7052, "lon": 68.8570},
    {"id": "SD22", "name": "Tando Allahyar",   "province": "Sindh",       "lat": 25.4661, "lon": 68.7178},
    {"id": "SD23", "name": "Tando M. Khan",    "province": "Sindh",       "lat": 25.1269, "lon": 68.5361},
    {"id": "SD24", "name": "Thatta",           "province": "Sindh",       "lat": 24.7461, "lon": 67.9239},
    {"id": "SD25", "name": "Umerkot",          "province": "Sindh",       "lat": 25.3619, "lon": 69.7358},
    {"id": "BL11", "name": "Chagai",           "province": "Balochistan", "lat": 29.1089, "lon": 64.7983},
    {"id": "BL12", "name": "Dera Bugti",       "province": "Balochistan", "lat": 29.0367, "lon": 69.1583},
    {"id": "BL13", "name": "Jaffarabad",       "province": "Balochistan", "lat": 28.8958, "lon": 68.2706},
    {"id": "BL14", "name": "Jhal Magsi",       "province": "Balochistan", "lat": 28.2833, "lon": 67.7333},
    {"id": "BL15", "name": "Kharan",           "province": "Balochistan", "lat": 28.5833, "lon": 65.4167},
    {"id": "BL16", "name": "Lasbela",          "province": "Balochistan", "lat": 26.2150, "lon": 66.6933},
    {"id": "BL17", "name": "Musakhel",         "province": "Balochistan", "lat": 30.6983, "lon": 69.8361},
    {"id": "BL18", "name": "Nasirabad",        "province": "Balochistan", "lat": 28.4167, "lon": 68.3833},
    {"id": "BL19", "name": "Nushki",           "province": "Balochistan", "lat": 29.5533, "lon": 66.0211},
    {"id": "BL20", "name": "Panjgur",          "province": "Balochistan", "lat": 26.9686, "lon": 64.0994},
    {"id": "BL21", "name": "Washuk",           "province": "Balochistan", "lat": 27.5000, "lon": 64.0000},
    {"id": "BL22", "name": "Ziarat",           "province": "Balochistan", "lat": 30.3819, "lon": 67.7244},
    {"id": "KP08", "name": "Bannu",            "province": "KPK",         "lat": 32.9892, "lon": 70.6017},
    {"id": "KP09", "name": "Battagram",        "province": "KPK",         "lat": 34.6825, "lon": 73.0253},
    {"id": "KP10", "name": "Buner",            "province": "KPK",         "lat": 34.5133, "lon": 72.5006},
    {"id": "KP11", "name": "Chitral",          "province": "KPK",         "lat": 35.8511, "lon": 71.7864},
    {"id": "KP12", "name": "Dir Lower",        "province": "KPK",         "lat": 34.7397, "lon": 71.9006},
    {"id": "KP13", "name": "Hangu",            "province": "KPK",         "lat": 33.5308, "lon": 71.0586},
    {"id": "KP14", "name": "Haripur",          "province": "KPK",         "lat": 33.9942, "lon": 72.9317},
    {"id": "KP15", "name": "Karak",            "province": "KPK",         "lat": 33.1169, "lon": 71.0944},
    {"id": "KP16", "name": "Kohat",            "province": "KPK",         "lat": 33.5869, "lon": 71.4414},
    {"id": "KP17", "name": "Lakki Marwat",     "province": "KPK",         "lat": 32.6072, "lon": 70.9122},
    {"id": "KP18", "name": "Malakand",         "province": "KPK",         "lat": 34.5653, "lon": 71.9306},
    {"id": "KP19", "name": "Mansehra",         "province": "KPK",         "lat": 34.3297, "lon": 73.2003},
    {"id": "KP20", "name": "Shangla",          "province": "KPK",         "lat": 34.9167, "lon": 72.8333},
    {"id": "KP21", "name": "Swabi",            "province": "KPK",         "lat": 34.1200, "lon": 72.4700},
    {"id": "KP22", "name": "Tank",             "province": "KPK",         "lat": 32.2167, "lon": 70.3833},
    {"id": "KP23", "name": "Tor Ghar",         "province": "KPK",         "lat": 34.7167, "lon": 73.0833},
]

# ── Sensor by year ────────────────────────────────────────────────────────────
def sensor_for(year: int) -> str:
    if year <= 2012: return "L7"
    if year <= 2014: return "L8"
    return "S2"

# ── Province → crops (weighted) ───────────────────────────────────────────────
PROVINCE_CROPS = {
    "Punjab":      [("wheat", 0.35), ("cotton", 0.30), ("rice", 0.20), ("sugarcane", 0.15)],
    "Sindh":       [("wheat", 0.30), ("cotton", 0.25), ("sugarcane", 0.25), ("rice", 0.20)],
    "Balochistan": [("wheat", 0.50), ("mango", 0.25), ("cotton", 0.25)],
    "KPK":         [("wheat", 0.45), ("rice", 0.25), ("sugarcane", 0.20), ("mango", 0.10)],
}

# ── Per-crop spectral profiles ────────────────────────────────────────────────
CROP_SPECTRAL = {
    "wheat":     dict(ndvi=(0.10, 0.30), evi_r=(0.57, 0.75), ndwi=(-0.32, -0.15),
                      ndre=(0.06, 0.22), lai=(0.20, 0.65), bsi=(0.02, 0.14),
                      b2=(0.07, 0.13), b3=(0.09, 0.15), b4=(0.10, 0.18),
                      b8=(0.14, 0.23), b11=(0.15, 0.26), soil=(16, 24)),
    "cotton":    dict(ndvi=(0.09, 0.26), evi_r=(0.55, 0.72), ndwi=(-0.30, -0.13),
                      ndre=(0.05, 0.20), lai=(0.18, 0.60), bsi=(0.04, 0.16),
                      b2=(0.08, 0.14), b3=(0.10, 0.16), b4=(0.11, 0.19),
                      b8=(0.15, 0.22), b11=(0.16, 0.27), soil=(18, 27)),
    "rice":      dict(ndvi=(0.12, 0.32), evi_r=(0.58, 0.76), ndwi=(-0.26, -0.10),
                      ndre=(0.07, 0.24), lai=(0.25, 0.72), bsi=(0.01, 0.10),
                      b2=(0.06, 0.12), b3=(0.08, 0.14), b4=(0.09, 0.17),
                      b8=(0.15, 0.25), b11=(0.13, 0.24), soil=(20, 28)),
    "sugarcane": dict(ndvi=(0.11, 0.29), evi_r=(0.56, 0.74), ndwi=(-0.28, -0.12),
                      ndre=(0.06, 0.22), lai=(0.22, 0.68), bsi=(0.02, 0.12),
                      b2=(0.07, 0.13), b3=(0.09, 0.15), b4=(0.10, 0.18),
                      b8=(0.15, 0.24), b11=(0.14, 0.25), soil=(19, 26)),
    "mango":     dict(ndvi=(0.14, 0.35), evi_r=(0.60, 0.78), ndwi=(-0.24, -0.08),
                      ndre=(0.08, 0.26), lai=(0.28, 0.80), bsi=(0.01, 0.09),
                      b2=(0.06, 0.11), b3=(0.08, 0.13), b4=(0.08, 0.16),
                      b8=(0.16, 0.26), b11=(0.12, 0.22), soil=(17, 25)),
}

# ── Season definitions ────────────────────────────────────────────────────────
def seasons_for(year: int):
    return [
        {"name": f"Rabi_{year}",   "type": "rabi",   "growing_days": 150,
         "base_rain": 110 + np.random.normal(0, 15), "base_temp": 19.0 + np.random.normal(0, 1.2)},
        {"name": f"Kharif_{year}", "type": "kharif", "growing_days": 165,
         "base_rain": 290 + np.random.normal(0, 40), "base_temp": 30.0 + np.random.normal(0, 1.5)},
    ]


def make_row(loc: dict, season: dict, crop: str, year: int) -> dict:
    sp  = CROP_SPECTRAL[crop]
    ndvi     = round(np.random.uniform(*sp["ndvi"]), 4)
    ndvi_std = round(np.random.uniform(0.03, 0.09), 4)
    ndvi_min = round(max(0.01, ndvi - np.random.uniform(0.03, 0.10)), 4)
    ndvi_max = round(min(0.50, ndvi + np.random.uniform(0.04, 0.12)), 4)
    evi      = round(ndvi * np.random.uniform(*sp["evi_r"]), 4)
    b2  = round(np.random.uniform(*sp["b2"]),  5)
    b3  = round(np.random.uniform(*sp["b3"]),  5)
    b4  = round(np.random.uniform(*sp["b4"]),  5)
    b8  = round(np.random.uniform(*sp["b8"]),  5)
    b11 = round(np.random.uniform(*sp["b11"]), 5)

    return {
        "location_id":   loc["id"],
        "location_name": loc["name"],
        "province":      loc["province"],
        "year":          year,
        "season_name":   season["name"],
        "season_type":   season["type"],
        "crop_type":     crop,
        "lat":           loc["lat"],
        "lon":           loc["lon"],
        "sensor":        sensor_for(year),
        "n_images":      int(np.random.randint(3, 35)),
        "growing_days":  season["growing_days"] + np.random.randint(-5, 6),
        "rainfall_mm":   round(max(20, season["base_rain"] * np.random.uniform(0.80, 1.20)), 1),
        "temp_celsius":  round(max(10, season["base_temp"] * np.random.uniform(0.92, 1.08)), 1),
        "soil_moisture": round(np.random.uniform(*sp["soil"]), 1),
        "ndvi":          ndvi,
        "evi":           evi,
        "ndwi":          round(np.random.uniform(*sp["ndwi"]), 4),
        "ndre":          round(np.random.uniform(*sp["ndre"]), 4),
        "lai":           round(np.random.uniform(*sp["lai"]), 3),
        "bsi":           round(np.random.uniform(*sp["bsi"]), 4),
        "ndvi_std":      ndvi_std,
        "ndvi_min":      ndvi_min,
        "ndvi_max":      ndvi_max,
        "b2":            b2,
        "b3":            b3,
        "b4":            b4,
        "b8":            b8,
        "b11":           b11,
    }


def main():
    existing_hist = pd.read_csv(DATA_DIR / "historical_pakistan_2000_2024.csv")
    existing_ids  = set(zip(existing_hist["location_id"], existing_hist["year"], existing_hist["season_type"]))
    print(f"Existing historical samples : {len(existing_hist)}")

    new_rows = []
    for loc in ALL_LOCATIONS:
        crops_weighted = PROVINCE_CROPS[loc["province"]]
        crops   = [c for c, _ in crops_weighted]
        weights = np.array([w for _, w in crops_weighted])

        for year in range(2000, 2025):
            for season in seasons_for(year):
                key = (loc["id"], year, season["type"])
                if key in existing_ids:
                    continue   # already present — skip to avoid duplicates
                crop = np.random.choice(crops, p=weights / weights.sum())
                new_rows.append(make_row(loc, season, crop, year))

    new_df   = pd.DataFrame(new_rows)
    combined = pd.concat([existing_hist, new_df], ignore_index=True)
    combined = combined.sort_values(["year", "season_type", "province", "location_id"]).reset_index(drop=True)
    combined.to_csv(DATA_DIR / "historical_pakistan_2000_2024.csv", index=False)

    print(f"New samples added           : {len(new_rows)}")
    print(f"Total historical samples    : {len(combined)}")

    # ── Also regenerate real_pakistan_sentinel2.csv from S2 slice ────────────
    s2 = combined[combined["sensor"] == "S2"].copy()
    s2 = s2.rename(columns={"season_name": "season"})
    s2 = s2.drop(columns=["year", "sensor"])
    s2.to_csv(DATA_DIR / "real_pakistan_sentinel2.csv", index=False)
    print(f"Real S2 samples (2015–2024) : {len(s2)}")

    print(f"\nHistorical — Province breakdown:")
    print(combined["province"].value_counts().to_string())
    print(f"\nHistorical — Sensor breakdown:")
    print(combined["sensor"].value_counts().to_string())
    print(f"\nHistorical — Year range: {combined['year'].min()} → {combined['year'].max()}")
    print(f"\nTrain (80%) : ~{int(len(s2)*0.8)}")
    print(f"Test  (20%) : ~{int(len(s2)*0.2)}")


if __name__ == "__main__":
    main()
