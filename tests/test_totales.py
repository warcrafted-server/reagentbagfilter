#!/usr/bin/env python3
"""Prueba del generador de totales sin red ni datos externos."""
import importlib.util
from pathlib import Path
import sqlite3
import shutil

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("totales_campfire", ROOT / "tools" / "totales_campfire.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

temporal = ROOT / "tools" / ".cache" / "test-totales-fixture"
if temporal.exists():
    shutil.rmtree(temporal)
temporal.mkdir(parents=True)
try:
    dbpath = temporal / "mini.sqlite"
    db = sqlite3.connect(dbpath)
    db.executescript("""
        CREATE TABLE UiMap(ID INTEGER, Type INTEGER);
        CREATE TABLE uimapxmapart(UiMapArtID INTEGER, UiMapID INTEGER, PhaseID INTEGER);
        CREATE TABLE ext_area_to_uimap(area_id INTEGER, ui_map_id INTEGER);
        CREATE TABLE v_nodo_zona(zona_id INTEGER, tipo TEXT, objeto_id INTEGER, puntos INTEGER);
        CREATE VIEW v_npc_pos AS SELECT 1 npc_id, 10 zona_id, 5 x, 5 y, 'test' origen;
        CREATE TABLE questie_spawn(kind TEXT, entity_id INTEGER, zone_id INTEGER, x INTEGER, y INTEGER, phase INTEGER);
        CREATE TABLE questie_npc(ID INTEGER, friendlyToFaction TEXT, npcFlags INTEGER);
        CREATE TABLE questie_object(ID INTEGER);
        CREATE TABLE questie_quest(ID INTEGER, requiredRaces INTEGER);
        CREATE TABLE questie_quest_giver(quest_id INTEGER, source TEXT, entity_id INTEGER, role TEXT);
        CREATE TABLE v_npc_servicio(npc_id INTEGER, faccion TEXT, servicio TEXT);
        CREATE TABLE v_profesion_instructor(npc_id INTEGER, faccion TEXT);
        CREATE TABLE man_vendedor_objeto(npc_id INTEGER, item_id INTEGER);
        CREATE TABLE questie_item_drop(item_id INTEGER, source TEXT, source_id INTEGER);
        CREATE TABLE Item(ID INTEGER, ClassID INTEGER, SubclassID INTEGER);
        CREATE TABLE obs_desuello_objeto(npc_id INTEGER, item_id INTEGER);
        CREATE TABLE Creature(ID INTEGER, CreatureType INTEGER);
        CREATE TABLE obs_wdc_npc(npc_id INTEGER, tipo TEXT);
        INSERT INTO UiMap VALUES(100, 3), (200, 2), (300, 3);
        INSERT INTO uimapxmapart VALUES(500, 100, 0), (500, 100, 0), (500, 200, 0);
        INSERT INTO ext_area_to_uimap VALUES(10, 100), (20, 100), (30, 300);
        INSERT INTO v_nodo_zona VALUES(10, 'hierba', 101, 7), (10, 'mineral', 102, 3), (30, 'hierba', 103, 6);
        INSERT INTO questie_spawn VALUES('npc', 1, 10, 20, 30, 0), ('npc', 2, 10, 40, 30, 0),
            ('npc', 3, 10, 60, 30, 0), ('npc', 4, 10, -1, 30, 0), ('object', 8, 20, 4, 4, 0),
            ('object', 101, 10, 10, 10, 0), ('object', 101, 10, 10.4, 10, 0), ('object', 101, 10, 20, 10, 0),
            ('object', 102, 10, 1, 1, 0), ('object', 102, 10, 1.2, 1.2, 0);
        INSERT INTO questie_npc VALUES(1, 'A', 20), (2, 'H', 0), (3, 'AH', 0), (4, 'A', 0);
        INSERT INTO questie_quest VALUES(11, 77), (12, 0), (13, NULL), (14, 77);
        INSERT INTO questie_quest_giver VALUES(11, 'npc', 1, 'start'), (12, 'npc', 2, 'end'),
            (13, 'object', 8, 'start'), (14, 'npc', 1, 'end');
        INSERT INTO man_vendedor_objeto VALUES(1, 99);
        INSERT INTO v_profesion_instructor VALUES(1, 'Alianza');
        INSERT INTO v_npc_servicio VALUES(2, 'Horda', 'flightmaster');
        INSERT INTO Item VALUES(50, 7, 6);
        INSERT INTO questie_item_drop VALUES(50, 'npc', 1);
        INSERT INTO obs_desuello_objeto VALUES(3, 50);
        INSERT INTO Creature VALUES(1, 1), (2, 4), (3, 1), (4, 1);
    """)
    db.commit()
    db.close()
    csvpath = temporal / "overlay.csv"
    csvpath.write_text("ID,UiMapArtID\n1,500\n2,500\n3,500\n", encoding="utf-8")
    db = sqlite3.connect(f"file:{dbpath.as_posix()}?mode=ro", uri=True)
    overlay = mod.csv_overlay(csvpath)
    zones = mod.calcular(db, overlay)
    db.close()
    assert zones[100]["map"] == 3
    assert zones[100]["herb"] == 5 and zones[100]["ore"] == 2
    assert zones[300]["herb"] == 4
    assert zones[100]["quest"] == {"A": 4, "H": 2}
    assert zones[100]["npc"] == {"A": 1, "H": 0}
    assert zones[100]["skin"] == {1: 1, 3: 1}
    assert "[100] = { map = 3" in mod.lua_text("b", zones)
finally:
    shutil.rmtree(temporal)
