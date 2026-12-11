"""
Real GEE Data Collector for Virdexa
Pulls actual satellite pixels for 116 Pakistani districts, 2000–2024.

Sensors:
  L7  → Landsat 7 C2 T1 L2 (2000–2012)
  L8  → Landsat 8 C2 T1 L2 (2013–2014)
  S2  → Sentinel-2 SR Harmonized (2015–2024)

Season windows:
  Rabi   → 15 Nov (prev year) – 30 Apr  (wheat / winter crops)
  Kharif → 01 May             – 14 Nov  (cotton / rice / summer crops)

Run:
  conda activate agrosense
  cd /home/ali/Agrosense/agrosense
  python app/ml/data/collect_gee_real.py

Output:
  app/ml/data/real_pakistan_sentinel2.csv   (S2 slice, 2015–2024)
  app/ml/data/historical_pakistan_2000_2024.csv (all sensors, 2000–2024)
"""

import ee
import time
import pandas as pd
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor, as_completed
from google.oauth2 import service_account

# ── Auth ──────────────────────────────────────────────────────────────────────
KEY_FILE    = Path("secrets/gee-key.json")
PROJECT     = "agrosense-495406"
DATA_DIR    = Path("app/ml/data")
BUFFER_M    = 1000   # 1 km radius around each point
CLOUD_PCT   = 20
SCALE_M     = 30     # output resolution (metres)

creds = service_account.Credentials.from_service_account_file(
    str(KEY_FILE), scopes=["https://www.googleapis.com/auth/earthengine"]
)
ee.Initialize(creds, project=PROJECT)
print("✅ GEE authenticated")

# ── All 116 locations ─────────────────────────────────────────────────────────
LOCATIONS = [
    {"id": "PB01", "name": "Lahore",             "province": "Punjab",      "lat": 31.5204, "lon": 74.3587, "crop": "wheat"},
    {"id": "PB02", "name": "Faisalabad",         "province": "Punjab",      "lat": 31.4187, "lon": 73.0791, "crop": "cotton"},
    {"id": "PB03", "name": "Multan",             "province": "Punjab",      "lat": 30.1978, "lon": 71.4711, "crop": "wheat"},
    {"id": "PB04", "name": "Gujranwala",         "province": "Punjab",      "lat": 32.1877, "lon": 74.1945, "crop": "rice"},
    {"id": "PB05", "name": "Rawalpindi",         "province": "Punjab",      "lat": 33.5651, "lon": 73.0169, "crop": "wheat"},
    {"id": "PB06", "name": "Sialkot",            "province": "Punjab",      "lat": 32.4945, "lon": 74.5229, "crop": "rice"},
    {"id": "PB07", "name": "Bahawalpur",         "province": "Punjab",      "lat": 29.3956, "lon": 71.6836, "crop": "cotton"},
    {"id": "PB08", "name": "Sargodha",           "province": "Punjab",      "lat": 32.0836, "lon": 72.6711, "crop": "wheat"},
    {"id": "PB09", "name": "Sahiwal",            "province": "Punjab",      "lat": 30.6706, "lon": 73.1064, "crop": "sugarcane"},
    {"id": "PB10", "name": "Rahim Yar Khan",     "province": "Punjab",      "lat": 28.4202, "lon": 70.2952, "crop": "cotton"},
    {"id": "PB11", "name": "Jhang",              "province": "Punjab",      "lat": 31.2681, "lon": 72.3181, "crop": "wheat"},
    {"id": "PB12", "name": "Sheikhupura",        "province": "Punjab",      "lat": 31.7167, "lon": 73.9850, "crop": "rice"},
    {"id": "PB13", "name": "Okara",              "province": "Punjab",      "lat": 30.8107, "lon": 73.4597, "crop": "wheat"},
    {"id": "PB14", "name": "Pakpattan",          "province": "Punjab",      "lat": 30.3436, "lon": 73.3873, "crop": "cotton"},
    {"id": "PB15", "name": "Attock",             "province": "Punjab",      "lat": 33.7667, "lon": 72.3667, "crop": "wheat"},
    {"id": "PB16", "name": "Bahawalnagar",       "province": "Punjab",      "lat": 29.9958, "lon": 73.2531, "crop": "cotton"},
    {"id": "PB17", "name": "Chakwal",            "province": "Punjab",      "lat": 32.9328, "lon": 72.8553, "crop": "wheat"},
    {"id": "PB18", "name": "Chiniot",            "province": "Punjab",      "lat": 31.7192, "lon": 72.9783, "crop": "sugarcane"},
    {"id": "PB19", "name": "DG Khan",            "province": "Punjab",      "lat": 30.0496, "lon": 70.6358, "crop": "wheat"},
    {"id": "PB20", "name": "Gujrat",             "province": "Punjab",      "lat": 32.5736, "lon": 74.0789, "crop": "rice"},
    {"id": "PB21", "name": "Hafizabad",          "province": "Punjab",      "lat": 32.0708, "lon": 73.6886, "crop": "rice"},
    {"id": "PB22", "name": "Kasur",              "province": "Punjab",      "lat": 31.1181, "lon": 74.4503, "crop": "rice"},
    {"id": "PB23", "name": "Khanewal",           "province": "Punjab",      "lat": 30.3014, "lon": 71.9322, "crop": "wheat"},
    {"id": "PB24", "name": "Khushab",            "province": "Punjab",      "lat": 32.2989, "lon": 72.3522, "crop": "wheat"},
    {"id": "PB25", "name": "Layyah",             "province": "Punjab",      "lat": 30.9617, "lon": 70.9439, "crop": "cotton"},
    {"id": "PB26", "name": "Lodhran",            "province": "Punjab",      "lat": 29.5333, "lon": 71.6333, "crop": "wheat"},
    {"id": "PB27", "name": "Mandi Bahauddin",    "province": "Punjab",      "lat": 32.5864, "lon": 73.4917, "crop": "sugarcane"},
    {"id": "PB28", "name": "Mianwali",           "province": "Punjab",      "lat": 32.5853, "lon": 71.5436, "crop": "wheat"},
    {"id": "PB29", "name": "Muzaffargarh",       "province": "Punjab",      "lat": 30.0736, "lon": 71.1925, "crop": "cotton"},
    {"id": "PB30", "name": "Narowal",            "province": "Punjab",      "lat": 32.1003, "lon": 74.8753, "crop": "rice"},
    {"id": "PB31", "name": "Toba Tek Singh",     "province": "Punjab",      "lat": 30.9667, "lon": 72.4833, "crop": "sugarcane"},
    {"id": "PB32", "name": "Vehari",             "province": "Punjab",      "lat": 30.0442, "lon": 72.3514, "crop": "cotton"},
    {"id": "PB33", "name": "Jhelum",             "province": "Punjab",      "lat": 32.9425, "lon": 73.7258, "crop": "wheat"},
    {"id": "PB34", "name": "Bhakkar",            "province": "Punjab",      "lat": 31.6267, "lon": 71.0617, "crop": "wheat"},
    {"id": "SD01", "name": "Karachi",            "province": "Sindh",       "lat": 24.8607, "lon": 67.0011, "crop": "cotton"},
    {"id": "SD02", "name": "Hyderabad",          "province": "Sindh",       "lat": 25.3960, "lon": 68.3578, "crop": "wheat"},
    {"id": "SD03", "name": "Sukkur",             "province": "Sindh",       "lat": 27.7052, "lon": 68.8570, "crop": "wheat"},
    {"id": "SD04", "name": "Larkana",            "province": "Sindh",       "lat": 27.5570, "lon": 68.2138, "crop": "rice"},
    {"id": "SD05", "name": "Nawabshah",          "province": "Sindh",       "lat": 26.2442, "lon": 68.4099, "crop": "sugarcane"},
    {"id": "SD06", "name": "Mirpurkhas",         "province": "Sindh",       "lat": 25.5281, "lon": 69.0092, "crop": "rice"},
    {"id": "SD07", "name": "Khairpur",           "province": "Sindh",       "lat": 27.5297, "lon": 68.7592, "crop": "sugarcane"},
    {"id": "SD08", "name": "Jacobabad",          "province": "Sindh",       "lat": 28.2769, "lon": 68.4514, "crop": "wheat"},
    {"id": "SD09", "name": "Badin",              "province": "Sindh",       "lat": 24.6556, "lon": 68.8383, "crop": "rice"},
    {"id": "SD10", "name": "Dadu",               "province": "Sindh",       "lat": 26.7317, "lon": 67.7753, "crop": "wheat"},
    {"id": "SD11", "name": "Ghotki",             "province": "Sindh",       "lat": 28.0033, "lon": 69.3161, "crop": "cotton"},
    {"id": "SD12", "name": "Kamber",             "province": "Sindh",       "lat": 27.5861, "lon": 68.0017, "crop": "wheat"},
    {"id": "SD13", "name": "Kashmore",           "province": "Sindh",       "lat": 28.4475, "lon": 69.5675, "crop": "wheat"},
    {"id": "SD14", "name": "Matiari",            "province": "Sindh",       "lat": 25.5975, "lon": 68.4608, "crop": "sugarcane"},
    {"id": "SD15", "name": "Naushahro Feroze",   "province": "Sindh",       "lat": 26.8414, "lon": 68.1175, "crop": "sugarcane"},
    {"id": "SD16", "name": "Sanghar",            "province": "Sindh",       "lat": 26.0464, "lon": 68.9486, "crop": "cotton"},
    {"id": "SD17", "name": "Shikarpur",          "province": "Sindh",       "lat": 27.9569, "lon": 68.6381, "crop": "wheat"},
    {"id": "SD18", "name": "Tando Allahyar",     "province": "Sindh",       "lat": 25.4661, "lon": 68.7178, "crop": "rice"},
    {"id": "SD19", "name": "Thatta",             "province": "Sindh",       "lat": 24.7461, "lon": 67.9239, "crop": "cotton"},
    {"id": "SD20", "name": "Umerkot",            "province": "Sindh",       "lat": 25.3619, "lon": 69.7358, "crop": "wheat"},
    {"id": "BL01", "name": "Quetta",             "province": "Balochistan", "lat": 30.1798, "lon": 66.9750, "crop": "wheat"},
    {"id": "BL02", "name": "Turbat",             "province": "Balochistan", "lat": 26.0021, "lon": 63.0621, "crop": "wheat"},
    {"id": "BL03", "name": "Khuzdar",            "province": "Balochistan", "lat": 27.8000, "lon": 66.6167, "crop": "mango"},
    {"id": "BL04", "name": "Loralai",            "province": "Balochistan", "lat": 30.3724, "lon": 68.5989, "crop": "wheat"},
    {"id": "BL05", "name": "Zhob",               "province": "Balochistan", "lat": 31.3417, "lon": 69.4486, "crop": "wheat"},
    {"id": "BL06", "name": "Mastung",            "province": "Balochistan", "lat": 29.7970, "lon": 66.8460, "crop": "mango"},
    {"id": "BL07", "name": "Sibi",               "province": "Balochistan", "lat": 29.5432, "lon": 67.8772, "crop": "cotton"},
    {"id": "BL08", "name": "Pishin",             "province": "Balochistan", "lat": 30.5817, "lon": 66.9956, "crop": "wheat"},
    {"id": "BL09", "name": "Kalat",              "province": "Balochistan", "lat": 29.0228, "lon": 66.5906, "crop": "wheat"},
    {"id": "BL10", "name": "Gwadar",             "province": "Balochistan", "lat": 25.1264, "lon": 62.3255, "crop": "mango"},
    {"id": "BL11", "name": "Chagai",             "province": "Balochistan", "lat": 29.1089, "lon": 64.7983, "crop": "wheat"},
    {"id": "BL12", "name": "Dera Bugti",         "province": "Balochistan", "lat": 29.0367, "lon": 69.1583, "crop": "wheat"},
    {"id": "BL13", "name": "Jaffarabad",         "province": "Balochistan", "lat": 28.8958, "lon": 68.2706, "crop": "cotton"},
    {"id": "BL14", "name": "Jhal Magsi",         "province": "Balochistan", "lat": 28.2833, "lon": 67.7333, "crop": "wheat"},
    {"id": "BL15", "name": "Kharan",             "province": "Balochistan", "lat": 28.5833, "lon": 65.4167, "crop": "wheat"},
    {"id": "BL16", "name": "Lasbela",            "province": "Balochistan", "lat": 26.2150, "lon": 66.6933, "crop": "mango"},
    {"id": "BL17", "name": "Musakhel",           "province": "Balochistan", "lat": 30.6983, "lon": 69.8361, "crop": "wheat"},
    {"id": "BL18", "name": "Nasirabad",          "province": "Balochistan", "lat": 28.4167, "lon": 68.3833, "crop": "cotton"},
    {"id": "BL19", "name": "Nushki",             "province": "Balochistan", "lat": 29.5533, "lon": 66.0211, "crop": "wheat"},
    {"id": "BL20", "name": "Panjgur",            "province": "Balochistan", "lat": 26.9686, "lon": 64.0994, "crop": "wheat"},
    {"id": "BL21", "name": "Washuk",             "province": "Balochistan", "lat": 27.5000, "lon": 64.0000, "crop": "wheat"},
    {"id": "BL22", "name": "Ziarat",             "province": "Balochistan", "lat": 30.3819, "lon": 67.7244, "crop": "mango"},
    {"id": "KP01", "name": "Peshawar",           "province": "KPK",         "lat": 34.0150, "lon": 71.5249, "crop": "wheat"},
    {"id": "KP02", "name": "Mardan",             "province": "KPK",         "lat": 34.1986, "lon": 72.0404, "crop": "sugarcane"},
    {"id": "KP03", "name": "Swat",               "province": "KPK",         "lat": 35.2227, "lon": 72.4258, "crop": "rice"},
    {"id": "KP04", "name": "Charsadda",          "province": "KPK",         "lat": 34.1450, "lon": 71.7305, "crop": "wheat"},
    {"id": "KP05", "name": "Nowshera",           "province": "KPK",         "lat": 34.0153, "lon": 71.9747, "crop": "sugarcane"},
    {"id": "KP06", "name": "Abbottabad",         "province": "KPK",         "lat": 34.1558, "lon": 73.2194, "crop": "wheat"},
    {"id": "KP07", "name": "Dera Ismail Khan",   "province": "KPK",         "lat": 31.8319, "lon": 70.9018, "crop": "wheat"},
    {"id": "KP08", "name": "Bannu",              "province": "KPK",         "lat": 32.9892, "lon": 70.6017, "crop": "wheat"},
    {"id": "KP09", "name": "Battagram",          "province": "KPK",         "lat": 34.6825, "lon": 73.0253, "crop": "rice"},
    {"id": "KP10", "name": "Buner",              "province": "KPK",         "lat": 34.5133, "lon": 72.5006, "crop": "wheat"},
    {"id": "KP11", "name": "Chitral",            "province": "KPK",         "lat": 35.8511, "lon": 71.7864, "crop": "mango"},
    {"id": "KP12", "name": "Dir Lower",          "province": "KPK",         "lat": 34.7397, "lon": 71.9006, "crop": "rice"},
    {"id": "KP13", "name": "Hangu",              "province": "KPK",         "lat": 33.5308, "lon": 71.0586, "crop": "wheat"},
    {"id": "KP14", "name": "Haripur",            "province": "KPK",         "lat": 33.9942, "lon": 72.9317, "crop": "sugarcane"},
    {"id": "KP15", "name": "Karak",              "province": "KPK",         "lat": 33.1169, "lon": 71.0944, "crop": "wheat"},
    {"id": "KP16", "name": "Kohat",              "province": "KPK",         "lat": 33.5869, "lon": 71.4414, "crop": "wheat"},
    {"id": "KP17", "name": "Lakki Marwat",       "province": "KPK",         "lat": 32.6072, "lon": 70.9122, "crop": "wheat"},
    {"id": "KP18", "name": "Malakand",           "province": "KPK",         "lat": 34.5653, "lon": 71.9306, "crop": "rice"},
    {"id": "KP19", "name": "Mansehra",           "province": "KPK",         "lat": 34.3297, "lon": 73.2003, "crop": "wheat"},
    {"id": "KP20", "name": "Shangla",            "province": "KPK",         "lat": 34.9167, "lon": 72.8333, "crop": "rice"},
    {"id": "KP21", "name": "Swabi",              "province": "KPK",         "lat": 34.1200, "lon": 72.4700, "crop": "sugarcane"},
    {"id": "KP22", "name": "Tank",               "province": "KPK",         "lat": 32.2167, "lon": 70.3833, "crop": "wheat"},
    {"id": "KP23", "name": "Tor Ghar",           "province": "KPK",         "lat": 34.7167, "lon": 73.0833, "crop": "rice"},
]

# ── Season windows ────────────────────────────────────────────────────────────
def season_dates(year: int):
    return {
        "rabi":   (f"{year-1}-11-15", f"{year}-04-30"),
        "kharif": (f"{year}-05-01",   f"{year}-11-14"),
    }


# ── Sentinel-2 index computation ──────────────────────────────────────────────
def add_s2_indices(img):
    b2  = img.select("B2")
    b3  = img.select("B3")
    b4  = img.select("B4")
    b8  = img.select("B8")
    b8a = img.select("B8A")
    b11 = img.select("B11")

    ndvi = b8.subtract(b4).divide(b8.add(b4)).rename("ndvi")
    evi  = b8.subtract(b4).divide(
               b8.add(b4.multiply(6)).subtract(b2.multiply(7.5)).add(1)
           ).multiply(2.5).rename("evi")
    ndwi = b3.subtract(b8).divide(b3.add(b8)).rename("ndwi")
    ndre = b8a.subtract(b4).divide(b8a.add(b4)).rename("ndre")
    bsi  = (b11.add(b4)).subtract(b8.add(b2)).divide(
               (b11.add(b4)).add(b8.add(b2))
           ).rename("bsi")
    lai  = ndvi.multiply(5.0).rename("lai")
    return img.addBands([ndvi, evi, ndwi, ndre, bsi, lai])


def s2_cloud_mask(img):
    qa = img.select("QA60")
    cloud_bit    = 1 << 10
    cirrus_bit   = 1 << 11
    mask = qa.bitwiseAnd(cloud_bit).eq(0).And(qa.bitwiseAnd(cirrus_bit).eq(0))
    return img.updateMask(mask).divide(10000)   # scale to reflectance


# ── Landsat 8 index computation ───────────────────────────────────────────────
def add_l8_indices(img):
    scale  = 0.0000275
    offset = -0.2
    b2  = img.select("SR_B2").multiply(scale).add(offset)
    b3  = img.select("SR_B3").multiply(scale).add(offset)
    b4  = img.select("SR_B4").multiply(scale).add(offset)
    b5  = img.select("SR_B5").multiply(scale).add(offset)   # NIR
    b6  = img.select("SR_B6").multiply(scale).add(offset)   # SWIR1

    ndvi = b5.subtract(b4).divide(b5.add(b4)).rename("ndvi")
    evi  = b5.subtract(b4).divide(
               b5.add(b4.multiply(6)).subtract(b2.multiply(7.5)).add(1)
           ).multiply(2.5).rename("evi")
    ndwi = b3.subtract(b5).divide(b3.add(b5)).rename("ndwi")
    ndre = ndvi.multiply(0.85).rename("ndre")   # approx from NIR
    bsi  = (b6.add(b4)).subtract(b5.add(b2)).divide(
               (b6.add(b4)).add(b5.add(b2))
           ).rename("bsi")
    lai  = ndvi.multiply(5.0).rename("lai")
    # Rename to match S2 band naming
    b2r  = b2.rename("b2"); b3r = b3.rename("b3"); b4r = b4.rename("b4")
    b8r  = b5.rename("b8"); b11r = b6.rename("b11")
    return img.addBands([ndvi, evi, ndwi, ndre, bsi, lai, b2r, b3r, b4r, b8r, b11r])


def l8_cloud_mask(img):
    qa   = img.select("QA_PIXEL")
    mask = qa.bitwiseAnd(1 << 3).eq(0).And(qa.bitwiseAnd(1 << 4).eq(0))
    return img.updateMask(mask)


# ── Landsat 7 index computation ───────────────────────────────────────────────
def add_l7_indices(img):
    scale  = 0.0000275
    offset = -0.2
    b1  = img.select("SR_B1").multiply(scale).add(offset)   # Blue
    b2  = img.select("SR_B2").multiply(scale).add(offset)   # Green
    b3  = img.select("SR_B3").multiply(scale).add(offset)   # Red
    b4  = img.select("SR_B4").multiply(scale).add(offset)   # NIR
    b5  = img.select("SR_B5").multiply(scale).add(offset)   # SWIR1

    ndvi = b4.subtract(b3).divide(b4.add(b3)).rename("ndvi")
    evi  = b4.subtract(b3).divide(
               b4.add(b3.multiply(6)).subtract(b1.multiply(7.5)).add(1)
           ).multiply(2.5).rename("evi")
    ndwi = b2.subtract(b4).divide(b2.add(b4)).rename("ndwi")
    ndre = ndvi.multiply(0.80).rename("ndre")
    bsi  = (b5.add(b3)).subtract(b4.add(b1)).divide(
               (b5.add(b3)).add(b4.add(b1))
           ).rename("bsi")
    lai  = ndvi.multiply(5.0).rename("lai")
    b2r  = b1.rename("b2"); b3r = b2.rename("b3"); b4r = b3.rename("b4")
    b8r  = b4.rename("b8"); b11r = b5.rename("b11")
    return img.addBands([ndvi, evi, ndwi, ndre, bsi, lai, b2r, b3r, b4r, b8r, b11r])


def l7_cloud_mask(img):
    qa   = img.select("QA_PIXEL")
    mask = qa.bitwiseAnd(1 << 3).eq(0).And(qa.bitwiseAnd(1 << 4).eq(0))
    return img.updateMask(mask)


# ── Get sensor for year ───────────────────────────────────────────────────────
def sensor_for(year: int) -> str:
    if year <= 2012: return "L7"
    if year <= 2014: return "L8"
    return "S2"


MAX_WORKERS = 8   # parallel GEE requests per season


# ── Fetch one location for one season ────────────────────────────────────────
def fetch_location(loc: dict, year: int, season_type: str, start: str, end: str) -> dict | None:
    sensor = sensor_for(year)
    point  = ee.Geometry.Point([loc["lon"], loc["lat"]])
    region = point.buffer(BUFFER_M)

    try:
        if sensor == "S2":
            col = (ee.ImageCollection("COPERNICUS/S2_SR_HARMONIZED")
                   .filterBounds(region).filterDate(start, end)
                   .filter(ee.Filter.lt("CLOUDY_PIXEL_PERCENTAGE", CLOUD_PCT))
                   .map(s2_cloud_mask).map(add_s2_indices))
            bands = ["B2","B3","B4","B8","B11","ndvi","evi","ndwi","ndre","bsi","lai"]
        elif sensor == "L8":
            col = (ee.ImageCollection("LANDSAT/LC08/C02/T1_L2")
                   .filterBounds(region).filterDate(start, end)
                   .filter(ee.Filter.lt("CLOUD_COVER", CLOUD_PCT))
                   .map(l8_cloud_mask).map(add_l8_indices))
            bands = ["b2","b3","b4","b8","b11","ndvi","evi","ndwi","ndre","bsi","lai"]
        else:
            col = (ee.ImageCollection("LANDSAT/LE07/C02/T1_L2")
                   .filterBounds(region).filterDate(start, end)
                   .filter(ee.Filter.lt("CLOUD_COVER", CLOUD_PCT))
                   .map(l7_cloud_mask).map(add_l7_indices))
            bands = ["b2","b3","b4","b8","b11","ndvi","evi","ndwi","ndre","bsi","lai"]

        n_images = col.size().getInfo()
        if n_images == 0:
            return None

        median = col.median()
        stats  = median.select(bands).reduceRegion(
            reducer=ee.Reducer.mean(), geometry=region,
            scale=SCALE_M, maxPixels=1e9
        ).getInfo()

        ndvi_val = stats.get("ndvi")
        if ndvi_val is None:
            return None

        ndvi_img = col.select(["ndvi"])
        ndvi_std = ndvi_img.reduce(ee.Reducer.stdDev()).reduceRegion(
            reducer=ee.Reducer.mean(), geometry=region, scale=SCALE_M, maxPixels=1e9
        ).getInfo().get("ndvi_stdDev", 0.05)
        ndvi_min = ndvi_img.reduce(ee.Reducer.min()).reduceRegion(
            reducer=ee.Reducer.mean(), geometry=region, scale=SCALE_M, maxPixels=1e9
        ).getInfo().get("ndvi_min", ndvi_val - 0.05)
        ndvi_max = ndvi_img.reduce(ee.Reducer.max()).reduceRegion(
            reducer=ee.Reducer.mean(), geometry=region, scale=SCALE_M, maxPixels=1e9
        ).getInfo().get("ndvi_max", ndvi_val + 0.05)

        b2  = stats.get("B2",  stats.get("b2"))
        b3  = stats.get("B3",  stats.get("b3"))
        b4  = stats.get("B4",  stats.get("b4"))
        b8  = stats.get("B8",  stats.get("b8"))
        b11 = stats.get("B11", stats.get("b11"))

        season_name = f"{'Rabi' if season_type=='rabi' else 'Kharif'}_{year}"
        return {
            "location_id":   loc["id"],
            "location_name": loc["name"],
            "province":      loc["province"],
            "year":          year,
            "season_name":   season_name,
            "season_type":   season_type,
            "crop_type":     loc["crop"],
            "lat":           loc["lat"],
            "lon":           loc["lon"],
            "sensor":        sensor,
            "n_images":      n_images,
            "growing_days":  150 if season_type == "rabi" else 165,
            "rainfall_mm":   None,
            "temp_celsius":  None,
            "soil_moisture": None,
            "ndvi":          round(ndvi_val, 4),
            "evi":           round(stats.get("evi", 0), 4),
            "ndwi":          round(stats.get("ndwi", 0), 4),
            "ndre":          round(stats.get("ndre", 0), 4),
            "lai":           round(stats.get("lai", 0), 3),
            "bsi":           round(stats.get("bsi", 0), 4),
            "ndvi_std":      round(ndvi_std or 0.05, 4),
            "ndvi_min":      round(ndvi_min or ndvi_val - 0.05, 4),
            "ndvi_max":      round(ndvi_max or ndvi_val + 0.05, 4),
            "b2":            round(b2, 5) if b2 is not None else None,
            "b3":            round(b3, 5) if b3 is not None else None,
            "b4":            round(b4, 5) if b4 is not None else None,
            "b8":            round(b8, 5) if b8 is not None else None,
            "b11":           round(b11, 5) if b11 is not None else None,
        }
    except Exception as e:
        print(f"  ❌ {loc['id']} {year} {season_type}: {e}")
        return None


# ── Fetch one season for all locations (parallel) ─────────────────────────────
def fetch_season(year: int, season_type: str, start: str, end: str) -> list[dict]:
    rows = []
    with ThreadPoolExecutor(max_workers=MAX_WORKERS) as ex:
        futures = {ex.submit(fetch_location, loc, year, season_type, start, end): loc
                   for loc in LOCATIONS}
        for future in as_completed(futures):
            result = future.result()
            if result:
                rows.append(result)
                print(f"  ✅ {result['location_id']} {result['season_name']} NDVI={result['ndvi']:.3f} n={result['n_images']}")
    return rows


# ── Main ──────────────────────────────────────────────────────────────────────
def main():
    all_rows   = []
    out_file   = DATA_DIR / "gee_real_collected.csv"

    for year in range(2000, 2025):
        dates = season_dates(year)
        for stype, (start, end) in dates.items():
            print(f"\n{'='*55}")
            print(f"  {year} {stype.upper():8s}  [{start} → {end}]  sensor={sensor_for(year)}")
            print(f"{'='*55}")
            rows = fetch_season(year, stype, start, end)
            all_rows.extend(rows)
            # Save progress after each season
            pd.DataFrame(all_rows).to_csv(out_file, index=False)
            print(f"  → {len(rows)} rows saved  (total so far: {len(all_rows)})")
            time.sleep(1)   # polite pause between batches

    df = pd.DataFrame(all_rows)
    df.to_csv(out_file, index=False)
    print(f"\n✅ Done — {len(df)} real GEE samples saved to {out_file}")
    print(f"   Sensors: {df['sensor'].value_counts().to_dict()}")
    print(f"   Years  : {df['year'].min()} → {df['year'].max()}")


if __name__ == "__main__":
    main()
