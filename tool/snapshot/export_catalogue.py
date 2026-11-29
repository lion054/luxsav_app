#!/usr/bin/env python3
"""Export the LuxSav catalogue for design builds.

Reads luxsav.com's database READ-ONLY over SSH (SELECT statements only) and
writes assets/fixtures/luxsav_catalogue.json plus resized photos in
assets/images/catalogue/. It exists because the public search APIs don't expose
destination descriptions, transport or room types; once they do (merge plan
Step 4), the app reads the live API instead and this tool can go.

Needs SSH access to the LuxSav server:
    LUXSAV_SSH=ubuntu@13.60.79.78 LUXSAV_SSH_KEY=~/Documents/tsokatravel/peachpy.pem \\
        python3 tool/snapshot/export_catalogue.py
"""
import html, io, json, os, re, shutil, subprocess, sys, urllib.parse, urllib.request
from PIL import Image, ImageStat

SSH = os.environ.get("LUXSAV_SSH", "ubuntu@13.60.79.78")
KEY = os.path.expanduser(os.environ.get("LUXSAV_SSH_KEY", "~/Documents/tsokatravel/peachpy.pem"))
BASE = "https://luxsav.com"
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
IMG_DIR = os.path.join(ROOT, "assets", "images", "catalogue")
OUT = os.path.join(ROOT, "assets", "fixtures", "luxsav_catalogue.json")

# Per destination, keep the review build small but representative.
CAPS = {"activity": 8, "day_trip": 5, "package": 6, "stay": 8}

def query(sql):
    """Run one read-only SELECT returning a single JSON value."""
    assert sql.lstrip().upper().startswith("SELECT"), "read-only exports only"
    cmd = ["ssh", "-o", "BatchMode=yes", "-i", KEY, SSH,
           "sudo mysql tsoka_portal --batch --raw --skip-column-names"]
    out = subprocess.run(cmd, input=sql, capture_output=True, text=True, check=True).stdout
    return json.loads(out.strip() or "[]")

def text(value):
    """HTML description -> plain paragraphs."""
    if not value:
        return ""
    value = re.sub(r"</p>|<br\s*/?>", "\n", value, flags=re.I)
    value = html.unescape(re.sub(r"<[^>]+>", "", value))
    return re.sub(r"\n\s*\n+", "\n\n", value).strip()

def photo(path, name, width=480):
    """Download a photo; skip missing, default and placeholder images."""
    if not path or path.rstrip("/").endswith("default.jpg"):
        return None
    url = f"{BASE}/img/{path}"
    try:
        with urllib.request.urlopen(urllib.request.Request(urllib.parse.quote(url, safe=":/"),
                                    headers={"User-Agent": "LuxSavCatalogue/1.0"}), timeout=40) as r:
            im = Image.open(io.BytesIO(r.read())).convert("RGB")
    except Exception:
        return None
    if max(ImageStat.Stat(im.resize((64, 64))).stddev) < 18:  # grey placeholder graphics
        return None
    if im.width > width:
        im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
    fname = re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")[:60] + ".jpg"
    im.save(os.path.join(IMG_DIR, fname), quality=66, optimize=True, progressive=True)
    return f"assets/images/catalogue/{fname}"

def main():
    shutil.rmtree(IMG_DIR, ignore_errors=True)
    os.makedirs(IMG_DIR, exist_ok=True)

    places = query("""SELECT JSON_ARRAYAGG(JSON_OBJECT('id',p.id,'name',p.name,'country',c.name,
        'image',p.image,'banner',p.banner,'teaser',p.teaser,'description',p.full))
        FROM lux_places p JOIN lux_countries c ON c.id=p.country_id;""")
    activities = query("""SELECT JSON_ARRAYAGG(JSON_OBJECT('id',id,'place_id',place_id,'name',name,
        'category',category,'type',activity_type,'duration',duration,'price',cost_per_night,
        'image',image,'description',description,'min_pax',min_pax,'max_pax',max_pax))
        FROM lux_activities;""")
    stays = query("""SELECT JSON_ARRAYAGG(JSON_OBJECT('id',a.id,'place_id',a.place_id,'name',a.hotel_name,
        'price',a.cost_per_night,'image',a.image,'description',a.description,'address',a.address,
        'includes',a.includes)) FROM lux_accomodations a;""")
    rooms = query("""SELECT JSON_ARRAYAGG(JSON_OBJECT('stay_id',acco_id,'name',type,'price',price,
        'description',description)) FROM lux_acco_rooms;""")
    transports = query("""SELECT JSON_ARRAYAGG(JSON_OBJECT('id',t.id,'place_id',t.place_id,'type',t.transport_type,
        'name',t.name,'description',t.description,'per_day',t.cost_per_day,'per_trip',t.cost_per_trip,
        'includes',t.includes)) FROM lux_transports t WHERE t.is_active=1;""")
    options = query("""SELECT JSON_ARRAYAGG(JSON_OBJECT('transport_id',transport_id,'name',option_name,
        'price_modifier',price_modifier,'capacity',capacity)) FROM lux_transport_options WHERE is_active=1;""")

    cat = {"source": BASE, "destinations": [], "services": []}
    for p in sorted(places, key=lambda p: p["id"]):
        img = photo(f"destinations/{p['banner'] or p['image']}", f"dest_{p['name']}", width=900)
        cat["destinations"].append({"id": p["id"], "name": p["name"], "country": p["country"], "image": img,
                                    "teaser": text(p["teaser"]), "description": text(p["description"])})
        place_name = p["name"]

        # Photographed items first, then top up without photos so every destination
        # shows what LuxSav actually sells (Harare and Nyanga have no activity photos).
        by_kind = {}
        for a in sorted((a for a in activities if a["place_id"] == p["id"]), key=lambda a: a["id"]):
            by_kind.setdefault(a["category"], []).append(a)
        for kind, items in by_kind.items():
            cap = CAPS.get(kind, 0)
            with_photo, without = [], []
            for a in items:
                if len(with_photo) >= cap:
                    break
                img = photo(f"activities/{a['image']}", f"{kind}_{a['id']}_{a['name']}")
                (with_photo if img else without).append((a, img))
            for a, img in (with_photo + without)[:cap]:
                cat["services"].append({"id": f"{kind}-{a['id']}", "category": "activity" if kind == "day_trip" else kind,
                    "subtype": kind, "name": a["name"], "destination_id": p["id"], "price": float(a["price"] or 0),
                    "price_unit": "per person", "duration_hours": a["duration"], "type": a["type"] or "",
                    "min_pax": a["min_pax"], "max_pax": a["max_pax"], "image": img, "description": text(a["description"])})

        for s in sorted((s for s in stays if s["place_id"] == p["id"]), key=lambda s: s["id"])[: CAPS["stay"]]:
            cat["services"].append({"id": f"stay-{s['id']}", "category": "stay", "subtype": "stay", "name": s["name"],
                "destination_id": p["id"], "price": float(s["price"] or 0), "price_unit": "per night",
                "image": photo(f"accommodation/{s['image']}", f"stay_{s['id']}_{s['name']}"),
                "description": text(s["description"]), "address": s["address"] or "", "includes": text(s["includes"]),
                "rooms": [{"name": r["name"], "price": float(r["price"] or 0)} for r in rooms if r["stay_id"] == s["id"]]})

        for t in (t for t in transports if t["place_id"] == p["id"]):
            per_trip = t["per_trip"] is not None
            cat["services"].append({"id": f"transport-{t['id']}", "category": "transport", "subtype": t["type"],
                "name": t["name"], "destination_id": p["id"],
                "price": float(t["per_day"] or 0), "price_unit": "per day",
                "price_per_trip": float(t["per_trip"]) if per_trip else None, "image": None,
                "description": text(t["description"]), "includes": text(t["includes"]),
                "vehicles": [{"name": o["name"], "extra": float(o["price_modifier"] or 0), "capacity": o["capacity"]}
                             for o in options if o["transport_id"] == t["id"]]})

    with open(OUT, "w") as f:
        json.dump(cat, f, indent=1, ensure_ascii=False)
    from collections import Counter
    print("destinations", len(cat["destinations"]), dict(Counter(s["category"] for s in cat["services"])))

if __name__ == "__main__":
    sys.exit(main())
