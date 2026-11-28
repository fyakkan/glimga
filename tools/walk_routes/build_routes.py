"""Pre-computes the real walking path of every Glimga walk (build time only).

For each walk in assets/data/walks.json and routes.json it asks the free
FOSSGIS OSRM foot router (routing.openstreetmap.de, profile "routed-foot")
for ONE route through all stops in order (back to the start for loops) and
writes into the same item:

  path              encoded polyline (precision 5), simplified to ~1 point
                    per 12 m
  distance_m        total walking distance
  leg_distances_m   distance between consecutive stops
  duration_minutes  walking time at 4.5 km/h (OSRM's own foot time is shown
                    in the summary for comparison)

Route data (c) OpenStreetMap contributors, routed with OSRM. Polite use: one
request per walk, descriptive User-Agent, 1.5 s pause between requests.
The app never calls a routing service.

    python3 tools/walk_routes/build_routes.py            # all walks
    python3 tools/walk_routes/build_routes.py --check     # summary only, no writing
"""

import json
import math
import sys
import time
import urllib.parse
import urllib.request
from collections import Counter

ROOT = __file__.rsplit("/tools/", 1)[0]
FILES = [f"{ROOT}/assets/data/walks.json", f"{ROOT}/assets/data/routes.json"]
PLACES = f"{ROOT}/assets/data/places.json"
SERVICES = [
    "https://routing.openstreetmap.de/routed-foot/route/v1/foot/",
    # Fallback: OSRM demo server (car profile only on most days; foot if offered).
    "https://router.project-osrm.org/route/v1/foot/",
]
USER_AGENT = "GlimgaRouteBuilder/1.0 (https://github.com/fyakkan/glimga; build-time route data for a hackathon app)"
WALK_M_PER_MIN = 75.0  # 4.5 km/h
MAX_DETOUR = 1.6
MIN_SPACING_M = 12.0


def haversine(a, b):
    lat1, lon1, lat2, lon2 = map(math.radians, (a[0], a[1], b[0], b[1]))
    h = math.sin((lat2 - lat1) / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin((lon2 - lon1) / 2) ** 2
    return 2 * 6371000 * math.asin(math.sqrt(h))


def decode(poly):
    points, index, lat, lon = [], 0, 0, 0
    while index < len(poly):
        for coord in (0, 1):
            shift = result = 0
            while True:
                b = ord(poly[index]) - 63
                index += 1
                result |= (b & 0x1F) << shift
                shift += 5
                if b < 0x20:
                    break
            delta = ~(result >> 1) if result & 1 else result >> 1
            if coord == 0:
                lat += delta
            else:
                lon += delta
        points.append((lat / 1e5, lon / 1e5))
    return points


def encode(points):
    out, plat, plon = [], 0, 0
    for lat, lon in points:
        ilat, ilon = round(lat * 1e5), round(lon * 1e5)
        for delta in (ilat - plat, ilon - plon):
            v = ~(delta << 1) if delta < 0 else delta << 1
            while v >= 0x20:
                out.append(chr((0x20 | (v & 0x1F)) + 63))
                v >>= 5
            out.append(chr(v + 63))
        plat, plon = ilat, ilon
    return "".join(out)


def simplify(points):
    """Keeps a point at least every MIN_SPACING_M metres (plus the last)."""
    kept = [points[0]]
    for p in points[1:-1]:
        if haversine(kept[-1], p) >= MIN_SPACING_M:
            kept.append(p)
    kept.append(points[-1])
    return kept


def stop_coords(walk, places):
    coords = []
    for s in walk["stops"]:
        if s.get("place_id"):
            p = places[s["place_id"]]
            coords.append((p["lat"], p["lon"]))
        else:
            coords.append((s["lat"], s["lon"]))
    if walk.get("loop"):
        coords.append(coords[0])
    return coords


def request(coords):
    path = ";".join(f"{lon:.6f},{lat:.6f}" for lat, lon in coords)
    query = urllib.parse.urlencode({"overview": "full", "geometries": "polyline", "steps": "true"})
    last_error = None
    for base in SERVICES:
        try:
            req = urllib.request.Request(f"{base}{path}?{query}", headers={"User-Agent": USER_AGENT})
            data = json.load(urllib.request.urlopen(req, timeout=40))
            if data.get("code") == "Ok":
                return base, data["routes"][0]
            last_error = data.get("code")
        except Exception as error:  # noqa: BLE001 - report and try the next service
            last_error = error
    raise SystemExit(f"No routing service answered ({last_error}). Walks left unchanged.")


def main():
    check_only = "--check" in sys.argv
    places = {p["id"]: p for p in json.load(open(PLACES))["items"]}
    rows = []
    for file in FILES:
        data = json.load(open(file))
        for walk in data["items"]:
            coords = stop_coords(walk, places)
            service, route = request(coords)
            time.sleep(1.5)
            points = decode(route["geometry"])
            simple = simplify(points)
            straight = sum(haversine(a, b) for a, b in zip(coords, coords[1:]))
            ratio = route["distance"] / straight if straight else 0
            # Street names walked on, longest first (for the "no main road
            # where a park path exists" check by a human).
            names = Counter()
            for leg in route["legs"]:
                for step in leg["steps"]:
                    names[step.get("name") or "(path without name)"] += step["distance"]
            rows.append((walk["id"], len(walk["stops"]), route["distance"], straight, ratio,
                         route["duration"] / 60, route["distance"] / WALK_M_PER_MIN, len(simple), names.most_common(5)))
            if not check_only:
                walk["path"] = encode(simple)
                walk["distance_m"] = round(route["distance"])
                walk["leg_distances_m"] = [round(leg["distance"]) for leg in route["legs"]]
                walk["duration_minutes"] = max(1, round(route["distance"] / WALK_M_PER_MIN))
        if not check_only:
            with open(file, "w") as f:
                json.dump(data, f, ensure_ascii=False, indent=2)
                f.write("\n")
    print(f"service: {service}")
    print(f"{'walk':26} {'stops':>5} {'route m':>8} {'line m':>7} {'ratio':>5} {'osrm min':>8} {'4.5kmh':>6} {'pts':>4}")
    for wid, n, dist, straight, ratio, osrm_min, our_min, pts, _ in rows:
        flag = "  <-- detour?" if ratio > MAX_DETOUR else ""
        print(f"{wid:26} {n:>5} {dist:>8.0f} {straight:>7.0f} {ratio:>5.2f} {osrm_min:>8.0f} {our_min:>6.0f} {pts:>4}{flag}")
    print("\nlongest named ways per walk (metres):")
    for wid, *_, names in rows:
        print(f"  {wid}: " + ", ".join(f"{n} {d:.0f}" for n, d in names))


if __name__ == "__main__":
    main()
