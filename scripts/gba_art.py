#!/usr/bin/env python3
"""Box art, screenshots and media for the Game Boy Advance games in a folder, from the LaunchBox Games Database.

Headless: no app and no browser. LaunchBox publishes its whole database as one file (Metadata.zip); the games are matched
on this Mac by their No-Intro file names, so nothing about the library goes out, and only the pictures are then downloaded
(images.launchbox-app.com). What is written goes where the NXForge Converter looks for it, under the game's title ID
(GBA.swift: 0BA0, the header's game code as hex, its version byte, 00):

  covers/<id>-front.jpg, -back.jpg, -spine.jpg   the box (an own image, -own.png, still wins in the app)
  covers/<id>-cart.png                           the cartridge (media)
  covers/<id>-logo.png                           the clear logo
  covers/<id>-hero.jpg                           fan art as the wide art, 2:1 2560 x 1280, only where there is none yet
  covers/store/<id>.json, <id>-NN.jpg            the details (overview, publisher, release date, genres, players, trailer)
                                                 and up to 12 screenshots, the title screen first

The box art is picked from the cartridge's own region first (a (USA) file gets the North American box), then the others.

    python3 scripts/gba_art.py /Volumes/Gaming/roms/gba [--covers DIR] [--metadata Metadata.zip] [--force]

Needs Pillow. Quit the converter first: it keeps the colours it read from the old covers (tints.json), which this clears.
"""
import argparse
import concurrent.futures
import io
import json
import os
import re
import sys
import time
import unicodedata
import urllib.request
import xml.etree.ElementTree as ET
import zipfile
from datetime import datetime, timezone

METADATA = "https://gamesdb.launchbox-app.com/Metadata.zip"
IMAGES = "https://images.launchbox-app.com/"
PLATFORM = "Nintendo Game Boy Advance"
AGENT = "NXForge-gba-art/1.0"
MAX_SHOTS = 12
HERO = (2560, 1280)

# the region names LaunchBox uses, for the regions a No-Intro file name gives
REGIONS = {
    "USA": ["North America", "United States"],
    "Europe": ["Europe", "United Kingdom", "Germany", "France", "Spain", "Italy", "The Netherlands"],
    "Australia": ["Australia", "Oceania"],
    "Japan": ["Japan"],
}
FALLBACK = ["North America", "United States", "World", None, "Europe", "United Kingdom", "Australia", "Japan"]

TYPES = {
    "front": ["Box - Front", "Box - Front - Reconstructed", "Fanart - Box - Front"],
    "back": ["Box - Back", "Box - Back - Reconstructed", "Fanart - Box - Back"],
    "spine": ["Box - Spine"],
    "cart": ["Cart - Front", "Fanart - Cart - Front"],
    "logo": ["Clear Logo"],
    "hero": ["Fanart - Background"],
}


def norm(s):
    s = unicodedata.normalize("NFKD", s or "").encode("ascii", "ignore").decode().lower().replace("&", "and")
    return re.sub(r"[^a-z0-9]", "", s)


def clean_name(file_name):
    """As gba_build.py: "Legend of Zelda, The - The Minish Cap (Europe) (En,Fr).zip" -> "The Legend of Zelda - The Minish Cap"."""
    n = re.sub(r"\s*[\(\[][^\)\]]*[\)\]]", "", os.path.splitext(file_name)[0]).strip()
    m = re.match(r"^(.*?), (The|A|An)( - .*)?$", n)
    if m:
        n = f"{m.group(2)} {m.group(1)}{m.group(3) or ''}"
    return n


def file_regions(file_name):
    """The LaunchBox regions to try first for a No-Intro file: "(USA, Europe)" -> North America, then Europe"""
    out = []
    for group in re.findall(r"\(([^)]*)\)", file_name):
        for part in (p.strip() for p in group.split(",")):
            out += [r for r in REGIONS.get(part, []) if r not in out]
        if out:
            break
    return out


def ranked(images, kinds, regions):
    """The images of these kinds, best first: by kind, then the preferred regions in turn, then any"""
    order = {r: n for n, r in enumerate(regions + FALLBACK)}
    out = []
    for kind in kinds:
        out += sorted((i for i in images if i.get("Type") == kind), key=lambda i: order.get(i.get("Region"), len(order)))
    return out


def pick(images, kinds, regions):
    r = ranked(images, kinds, regions)
    return r[0] if r else None


def shots(images, regions, limit=MAX_SHOTS):
    title = [i for i in images if i.get("Type") == "Screenshot - Game Title"]
    play = [i for i in images if i.get("Type") == "Screenshot - Gameplay"]
    order = {r: n for n, r in enumerate(regions + FALLBACK)}
    title.sort(key=lambda i: order.get(i.get("Region"), 99))
    return (title[:1] + play)[:limit]


def title_id(header):
    code = header[0xAC:0xB0].decode("ascii", "replace")
    return "0BA0" + code.encode("ascii", "replace").hex().upper() + f"{header[0xBC]:02X}00"


def read_header(path):
    if path.lower().endswith(".zip"):
        with zipfile.ZipFile(path) as z:
            name = next((n for n in z.namelist() if n.lower().endswith((".gba", ".agb"))), None)
            if not name:
                return None
            with z.open(name) as f:
                return f.read(0xC0)
    with open(path, "rb") as f:
        return f.read(0xC0)


def released(iso):
    """"2001-06-11T00:00:00-07:00" -> "11/06/2001", the day first as StoreInfo keeps it"""
    m = re.match(r"(\d{4})-(\d{2})-(\d{2})", iso or "")
    return f"{m.group(3)}/{m.group(2)}/{m.group(1)}" if m else None


def youtube_id(url):
    m = re.search(r"(?:v=|youtu\.be/|embed/)([A-Za-z0-9_-]{11})", url or "")
    return m.group(1) if m else None


def load_database(path):
    """The GBA games, their other names and their pictures, from Metadata.zip"""
    games, alts, imgs = {}, {}, {}
    with zipfile.ZipFile(path) as z, z.open("Metadata.xml") as f:
        for _, el in ET.iterparse(f):
            if el.tag == "Game":
                if el.findtext("Platform") == PLATFORM:
                    games[el.findtext("DatabaseID")] = {c.tag: c.text for c in el}
                el.clear()
            elif el.tag == "GameAlternateName":
                alts.setdefault(el.findtext("DatabaseID"), []).append(el.findtext("AlternateName"))
                el.clear()
            elif el.tag == "GameImage":
                imgs.setdefault(el.findtext("DatabaseID"), []).append({c.tag: c.text for c in el})
                el.clear()
    return games, {k: v for k, v in alts.items() if k in games}, {k: v for k, v in imgs.items() if k in games}


def matcher(games, alts):
    by = {}
    for gid, g in games.items():
        for n in [g.get("Name")] + alts.get(gid, []):
            by.setdefault(norm(n), gid)

    def find(file_name):
        c = clean_name(file_name)
        for cand in (c, c.replace(" - ", ": "), re.sub(r" - .*", "", c)):
            if norm(cand) in by:
                return by[norm(cand)]
        return None
    return find


def get(url, tries=4):
    for n in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=60) as r:
                return r.read()
        except Exception:
            if n == tries - 1:
                raise
            time.sleep(1.5 * (n + 1))


def legal_flap(img):
    """Whether a spine scan is a European box's other side: the white block of CE and legal text in its upper part, no title"""
    w, h = img.size
    top = img.convert("RGB").crop((0, int(h * 0.05), w, int(h * 0.4))).resize((40, 140))
    px = top.load()
    white = sum(1 for x in range(40) for y in range(140) if min(px[x, y]) > 195 and max(px[x, y]) - min(px[x, y]) < 30)
    return white / (40 * 140) >= 0.3


def save(data, dest, kind):
    from PIL import Image
    img = Image.open(io.BytesIO(data))
    img.load()
    if kind in ("cart", "logo"):
        img.convert("RGBA").save(dest, "PNG", optimize=True)
        return
    if kind == "hero":
        w, h = img.size
        want = HERO[0] / HERO[1]
        if w / h > want:
            nw = int(h * want)
            img = img.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
        else:
            nh = int(w / want)
            img = img.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
        img = img.resize(HERO, Image.LANCZOS)
    if kind == "spine" and img.width > img.height:
        img = img.rotate(-90, expand=True)   # a spine scanned lying down: stood up, its title reading top to bottom
    if kind == "spine" and legal_flap(img):
        raise ValueError("the legal side, not the spine")
    if kind in ("front", "back", "spine") and img.height > 2000:
        img = img.resize((max(1, round(img.width * 2000 / img.height)), 2000), Image.LANCZOS)
    if img.mode in ("RGBA", "LA", "P"):
        img = img.convert("RGBA")
        flat = Image.new("RGB", img.size, (0, 0, 0))
        flat.paste(img, mask=img.split()[3])
        img = flat
    img.convert("RGB").save(dest, "JPEG", quality=92)


def plan(game_file, gid, games, imgs):
    """What to fetch for one game: [(kind, image, destination name)] and its details"""
    regions = file_regions(game_file)
    pics = imgs.get(gid, [])
    jobs = []
    for kind, kinds in TYPES.items():
        r = ranked(pics, kinds, regions)
        if r:
            jobs.append((kind, r))
    g = games[gid]
    genres = [s.strip() for s in (g.get("Genres") or "").split(";") if s.strip()]
    players = int(g["MaxPlayers"]) if (g.get("MaxPlayers") or "").isdigit() else None
    vid = youtube_id(g.get("VideoURL"))
    info = {
        "title": g.get("Name"),
        "publisher": g.get("Publisher"),
        "released": released(g.get("ReleaseDate")),
        "genres": genres,
        "playersFrom": 1 if players else None,
        "playersTo": players,
        "excerpt": None,
        "about": [p.strip() for p in (g.get("Overview") or "").split("\n") if p.strip()],
        "modes": ["Handheld"],
        "page": f"https://gamesdb.launchbox-app.com/games/details/{gid}",
        "shots": [IMAGES + s["FileName"] for s in shots(pics, regions)],
        "trailers": [{"youtube": vid}] if vid else [],
        # Swift's JSONDecoder reads a Date as seconds since 2001-01-01
        "fetched": time.time() - 978307200,
    }
    if g.get("Developer"):
        info["developer"] = g["Developer"]
    return jobs, info


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("folder", help="the Game Boy Advance games folder")
    ap.add_argument("--covers", default=os.path.expanduser("~/Library/Application Support/NXForge Converter/covers"))
    ap.add_argument("--metadata", help="a Metadata.zip already downloaded (else it is fetched, about 110 MB)")
    ap.add_argument("--force", action="store_true", help="fetch pictures again even when they are on disk")
    ap.add_argument("--report", help="write what was found for each game to this JSON file")
    a = ap.parse_args()

    meta = a.metadata
    if not meta:
        meta = os.path.join(a.covers, "launchbox-Metadata.zip")
        if not os.path.exists(meta) or time.time() - os.path.getmtime(meta) > 7 * 86400:
            print("Downloading the LaunchBox database…", flush=True)
            with open(meta + ".part", "wb") as f:
                f.write(get(METADATA))
            os.replace(meta + ".part", meta)
    print("Reading the database…", flush=True)
    games, alts, imgs = load_database(meta)
    find = matcher(games, alts)

    store = os.path.join(a.covers, "store")
    os.makedirs(store, exist_ok=True)
    work, report, keys = [], [], []
    found = []
    for top, dirs, names in os.walk(a.folder):   # the folder and the ones in it (Japan/, Homebrew/), as the app lists them
        dirs[:] = sorted(d for d in dirs if not d.startswith("."))
        found += [os.path.join(top, n) for n in sorted(names) if not n.startswith(".") and n.lower().endswith((".gba", ".agb", ".zip"))]
    for path in found:
        fn = os.path.basename(path)
        try:
            header = read_header(path)
        except (OSError, zipfile.BadZipFile):
            continue
        if not header:
            continue
        key = title_id(header)
        gid = find(fn)
        row = {"file": fn, "key": key, "launchbox": gid, "name": games[gid]["Name"] if gid else None, "got": []}
        report.append(row)
        if not gid:
            print(f"  not found: {fn}")
            continue
        keys.append(key)
        jobs, info = plan(fn, gid, games, imgs)
        for kind, imgs_ in jobs:
            ext = "png" if kind in ("cart", "logo") else "jpg"
            dest = os.path.join(a.covers, f"{key}-{kind}.{ext}")
            if kind == "hero" and os.path.exists(dest):
                continue    # Nintendo Life's or the store's wide art stays
            if kind == "spine" and os.path.exists(dest):
                from PIL import Image
                with Image.open(dest) as old:
                    if legal_flap(old):
                        os.remove(dest)
            row["got"].append(kind)
            if a.force or not os.path.exists(dest):
                # every spine is tried: many European scans are the box's legal side
                work.append(([IMAGES + i["FileName"] for i in (imgs_ if kind == "spine" else imgs_[:3])], dest, kind))
        for n, url in enumerate(info["shots"]):
            dest = os.path.join(store, f"{key}-{n + 1:02d}.jpg")
            if a.force or not os.path.exists(dest):
                work.append(([url], dest, "shot"))
        row["got"].append(f"{len(info['shots'])} shots")
        with open(os.path.join(store, f"{key}.json"), "w") as f:
            json.dump({k: v for k, v in info.items() if v is not None}, f, indent=1)
        none = os.path.join(store, f"{key}.none")
        if os.path.exists(none):
            os.remove(none)

    print(f"{len(keys)} of {len(report)} games found; {len(work)} pictures to fetch", flush=True)
    failed = []

    def one(job):
        urls, dest, kind = job
        err = None
        for url in urls:   # a picture that will not open: the next best of its kind
            try:
                save(get(url), dest + ".part", kind if kind != "shot" else "front")
                os.replace(dest + ".part", dest)
                return
            except Exception as e:
                err = (url, str(e))
        if kind == "spine" and err and "legal side" in err[1]:
            return   # no real spine: the app draws one
        failed.append(err)
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        for n, _ in enumerate(pool.map(one, work), 1):
            if n % 50 == 0:
                print(f"  {n}/{len(work)}", flush=True)

    # the colours read from the old covers go; the app reads them again from the new ones
    tints = os.path.join(a.covers, "tints.json")
    if os.path.exists(tints):
        with open(tints) as f:
            t = json.load(f)
        with open(tints, "w") as f:
            json.dump({k: v for k, v in t.items() if k not in keys}, f)
    if a.report:
        with open(a.report, "w") as f:
            json.dump(report, f, indent=1)
    for url, e in failed:
        print(f"  failed: {url}: {e}")
    print(f"Done: {len(work) - len(failed)} pictures saved, {len(failed)} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
