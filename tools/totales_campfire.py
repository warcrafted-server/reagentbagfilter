#!/usr/bin/env python3
"""Genera los totales por zona que consume Campfire."""
import argparse
import csv
import json
import math
from pathlib import Path
import sqlite3
import sys
import urllib.request

ROOT = Path(__file__).resolve().parents[1]


def csv_overlay(path):
    with Path(path).open(encoding="utf-8-sig", newline="") as archivo:
        return list(csv.DictReader(archivo))


def datos_overlay(wowdata, path):
    if path:
        return csv_overlay(path)
    build = json.loads((wowdata / "datos" / "extraccion.json").read_text(encoding="utf-8"))["build"]
    cache = ROOT / "tools" / ".cache"
    cache.mkdir(parents=True, exist_ok=True)
    destino = cache / f"WorldMapOverlay-{build}.csv"
    if not destino.is_file():
        url = f"https://wago.tools/db2/WorldMapOverlay/csv?build={build}"
        with urllib.request.urlopen(url, timeout=60) as respuesta:
            destino.write_bytes(respuesta.read())
    return csv_overlay(destino)


def calcular(db, overlay):
    db.row_factory = sqlite3.Row
    zonas = {int(r["ID"]): {"map": 0, "herb": 0, "ore": 0,
                            "quest": {"A": 0, "H": 0}, "npc": {"A": 0, "H": 0}, "skin": {}}
             for r in db.execute("SELECT ID FROM UiMap WHERE Type=3 ORDER BY ID")}
    por_art = {}
    for row in overlay:
        art = int(row["UiMapArtID"])
        por_art[art] = por_art.get(art, 0) + 1
    art_mapas = {}
    for r in db.execute("SELECT UiMapArtID, UiMapID FROM uimapxmapart WHERE PhaseID=0"):
        art_mapas.setdefault(int(r["UiMapArtID"]), set()).add(int(r["UiMapID"]))
    for art, cuantos in por_art.items():
        for mapa in art_mapas.get(art, ()):
            if mapa in zonas:
                zonas[mapa]["map"] += cuantos

    def area_mapas(area_ids):
        res = set()
        for area in area_ids:
            res.update(int(r[0]) for r in db.execute("SELECT ui_map_id FROM ext_area_to_uimap WHERE area_id=?", (area,)))
        return res & zonas.keys()

    nodos = db.execute("SELECT zona_id, tipo, objeto_id, SUM(puntos) n FROM v_nodo_zona GROUP BY zona_id, tipo, objeto_id").fetchall()
    tipos_por_objeto = {}
    for r in nodos:
        tipos_por_objeto.setdefault(int(r["objeto_id"]), set()).add(r["tipo"])
    positions = {}
    for r in db.execute("SELECT entity_id, zone_id, x, y FROM questie_spawn WHERE kind='object' AND x>=0"):
        x, y, entity = float(r["x"]), float(r["y"]), int(r["entity_id"])
        if not (0 <= x <= 100 and 0 <= y <= 100) or entity not in tipos_por_objeto:
            continue
        for mapa in area_mapas([r["zone_id"]]):
            for tipo in tipos_por_objeto[entity]:
                positions.setdefault((mapa, tipo, entity), []).append((x, y))

    def distinct(points):
        kept = []
        for x, y in points:
            if not any((x - a) ** 2 + (y - b) ** 2 < 0.8 ** 2 for a, b in kept):
                kept.append((x, y))
        return len(kept)

    observed = {}
    for key, points in positions.items():
        observed[key] = (len(points), distinct(points))
    global_ratio = {}
    for tipo in {r["tipo"] for r in nodos}:
        total = sum(v[0] for (zone, kind, _), v in observed.items() if kind == tipo)
        unique = sum(v[1] for (zone, kind, _), v in observed.items() if kind == tipo)
        global_ratio[tipo] = unique / total if total else 1
    raw_nodes = {}
    node_positions = {}
    for r in nodos:
        key = "herb" if r["tipo"] == "hierba" else "ore" if r["tipo"] == "mineral" else None
        if key:
            for mapa in area_mapas([r["zona_id"]]):
                raw_nodes[(mapa, r["tipo"])] = raw_nodes.get((mapa, r["tipo"]), 0) + int(r["n"] or 0)
                pos = observed.get((mapa, r["tipo"], int(r["objeto_id"])))
                if pos:
                    old = node_positions.get((mapa, r["tipo"]), (0, 0))
                    node_positions[(mapa, r["tipo"])] = (old[0] + pos[0], old[1] + pos[1])
    for (mapa, tipo), n in raw_nodes.items():
        positions_total, distinct_total = node_positions.get((mapa, tipo), (0, 0))
        ratio = distinct_total / positions_total if positions_total else global_ratio.get(tipo, 1)
        key = "herb" if tipo == "hierba" else "ore"
        zonas[mapa][key] += int(math.floor(n * ratio + 0.5))

    # Índice de zonas por entidad basado en las apariciones y posiciones observadas.
    npc_zonas = {}
    for r in db.execute("SELECT npc_id, zona_id FROM v_npc_pos"):
        for mapa in area_mapas([r["zona_id"]]):
            npc_zonas.setdefault(int(r["npc_id"]), set()).add(mapa)
    obj_zonas = {}
    for r in db.execute("SELECT entity_id, zone_id FROM questie_spawn WHERE kind='object'"):
        for mapa in area_mapas([r["zone_id"]]):
            obj_zonas.setdefault(int(r["entity_id"]), set()).add(mapa)
    questie = {int(r["ID"]): (r["friendlyToFaction"], int(r["npcFlags"] or 0))
               for r in db.execute("SELECT ID, friendlyToFaction, npcFlags FROM questie_npc")}
    quest_races = {int(r["ID"]): r["requiredRaces"] for r in db.execute("SELECT ID, requiredRaces FROM questie_quest")}
    quests_en_zona = {m: {"A": set(), "H": set()} for m in zonas}
    for r in db.execute("SELECT quest_id, source, entity_id FROM questie_quest_giver"):
        if r["source"] == "npc":
            maps = npc_zonas.get(int(r["entity_id"]), set())
            if not maps:
                maps = set()
                for s in db.execute("SELECT zone_id FROM questie_spawn WHERE kind='npc' AND entity_id=?", (r["entity_id"],)):
                    maps.update(area_mapas([s[0]]))
        elif r["source"] == "object":
            maps = obj_zonas.get(int(r["entity_id"]), set())
        else:
            continue
        quest_id = int(r["quest_id"])
        if quest_id not in quest_races:
            friendly = questie.get(int(r["entity_id"]), (None, 0))[0] if r["source"] == "npc" else None
            facs = ("A", "H") if friendly == "AH" else (friendly,) if friendly in ("A", "H") else ()
        else:
            races = quest_races[quest_id]
            if races in (None, 0, "0", ""):
                facs = ("A", "H")
            else:
                mask = int(races)
                facs = tuple(f for f, bit in (("A", 77), ("H", 178)) if mask & bit)
        for mapa in maps:
            for fac in facs:
                quests_en_zona[mapa][fac].add(int(r["quest_id"]))
    for mapa, facs in quests_en_zona.items():
        for fac in ("A", "H"):
            zonas[mapa]["quest"][fac] = len(facs[fac])

    servicio_fac = {}
    for r in db.execute("SELECT npc_id, faccion FROM v_npc_servicio"):
        servicio_fac.setdefault(int(r["npc_id"]), []).append(r["faccion"])
    for r in db.execute("SELECT npc_id, faccion FROM v_profesion_instructor"):
        servicio_fac.setdefault(int(r["npc_id"]), []).append(r["faccion"])
    vendedores = {int(r[0]) for r in db.execute("SELECT DISTINCT npc_id FROM man_vendedor_objeto")}
    instructores = {int(r[0]) for r in db.execute("SELECT DISTINCT npc_id FROM v_profesion_instructor")}
    flights = {int(r[0]) for r in db.execute("SELECT DISTINCT npc_id FROM v_npc_servicio WHERE servicio='flightmaster'")}
    ids = vendedores | instructores | flights | {n for n, (_, flags) in questie.items() if flags & (4 | 16 | 8)}
    for npc in ids:
        friendly, flags = questie.get(npc, (None, 0))
        if friendly in ("A", "H", "AH"):
            facs = ("A", "H") if friendly == "AH" else (friendly,)
        else:
            vals = servicio_fac.get(npc, [])
            facs = tuple(f for f, names in (("A", {"Alianza", "Ambas"}), ("H", {"Horda", "Ambas"}))
                         if any(v in names for v in vals))
        for mapa in npc_zonas.get(npc, ()):
            for fac in facs:
                zonas[mapa]["npc"][fac] += 1

    desollables = {int(r[0]) for r in db.execute("""
        SELECT DISTINCT d.source_id FROM questie_item_drop d JOIN Item i ON i.ID=d.item_id
        WHERE d.source='npc' AND i.ClassID=7 AND i.SubclassID=6
        UNION SELECT DISTINCT o.npc_id FROM obs_desuello_objeto o JOIN Item i ON i.ID=o.item_id
        WHERE i.ClassID=7 AND i.SubclassID=6
    """)}
    tipos = {int(r["ID"]): r["CreatureType"] for r in db.execute("SELECT ID, CreatureType FROM Creature")}
    fallback = {int(r["npc_id"]): r["tipo"] for r in db.execute("SELECT npc_id, tipo FROM obs_wdc_npc")}
    apariciones = db.execute("SELECT entity_id, zone_id, COUNT(*) n FROM questie_spawn WHERE kind='npc' AND x>=0 GROUP BY entity_id, zone_id").fetchall()
    for r in apariciones:
        npc = int(r["entity_id"])
        tipo = tipos.get(npc)
        if tipo is None:
            nombre_tipo = str(fallback.get(npc, "")).casefold()
            if any(s in nombre_tipo for s in ("humanoid", "elemental", "mecánic", "mechanic")):
                continue
        elif int(tipo) in (4, 7, 9):
            continue
        if npc not in desollables:
            continue
        for mapa in area_mapas([r["zone_id"]]):
            zonas[mapa]["skin"][npc] = zonas[mapa]["skin"].get(npc, 0) + int(r["n"])

    for valor in zonas.values():
        valor["skin"] = dict(sorted(valor["skin"].items()))
    return dict(sorted(zonas.items()))


def lua_text(build, zones):
    lineas = ["-- Generado por tools/totales_campfire.py; no editar a mano.", "local _, NS = ...", "NS.CampfireTotals = {", f'    build = "{build}",', "    zones = {"]
    for mapa, z in zones.items():
        skin = ", ".join(f"[{npc}] = {n}" for npc, n in z["skin"].items())
        lineas.append(f'        [{mapa}] = {{ map = {z["map"]}, herb = {z["herb"]}, ore = {z["ore"]}, quest = {{ A = {z["quest"]["A"]}, H = {z["quest"]["H"]} }}, npc = {{ A = {z["npc"]["A"]}, H = {z["npc"]["H"]} }}, skin = {{ {skin} }} }},')
    lineas.extend(["    },", "}", ""])
    return "\n".join(lineas)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--wowdata", type=Path, default=Path("../wowdata"))
    parser.add_argument("--lua", type=Path, default=Path("Campfire/CampfireTotals.lua"))
    parser.add_argument("--web", type=Path, default=Path("../addons-web/base/totales.json"))
    parser.add_argument("--overlay", type=Path)
    args = parser.parse_args(argv)
    wowdata = args.wowdata if args.wowdata.is_absolute() else ROOT / args.wowdata
    try:
        overlay = datos_overlay(wowdata, args.overlay)
        build = json.loads((wowdata / "datos" / "extraccion.json").read_text(encoding="utf-8"))["build"]
        dbpath = wowdata / "datos" / "wow.sqlite"
        db = sqlite3.connect(f"file:{dbpath.as_posix()}?mode=ro", uri=True)
        zones = calcular(db, overlay)
        db.close()
        lua = args.lua if args.lua.is_absolute() else ROOT / args.lua
        web = args.web if args.web.is_absolute() else ROOT / args.web
        lua.parent.mkdir(parents=True, exist_ok=True)
        web.parent.mkdir(parents=True, exist_ok=True)
        lua.write_text(lua_text(build, zones), encoding="utf-8", newline="\n")
        web.write_text(json.dumps({"build": build, "zones": {str(k): v for k, v in zones.items()}}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
        return 0
    except (OSError, sqlite3.Error, KeyError, ValueError, urllib.error.URLError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
