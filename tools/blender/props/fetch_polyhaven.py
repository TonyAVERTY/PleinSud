#!/usr/bin/env python3
"""Télécharge des modèles CC0 de Poly Haven (glTF 1k) dans tools/blender/_cache/polyhaven/<id>/.
Usage : python3 tools/blender/props/fetch_polyhaven.py id1 id2 ...  (sans argument : tous ceux des boutiques)"""
import json, os, sys, urllib.request

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "_cache", "polyhaven")
SHOP_MODELS = ["croissant", "hamburger_buns", "carrot_cake", "strawberry_chocolate_cake", "wicker_basket_01", "wooden_cutting_board",
               "CashRegister_01", "wooden_display_shelves_01", "wooden_crate_01", "wooden_crate_02", "plastic_crate_01", "food_apple_01",
               "lemon", "bananas", "yellow_onion", "sweet_potato", "wine_bottles_01", "russian_food_cans_01", "long_life_food",
               "steel_frame_shelves_01", "tea_set_01", "brass_pot_01", "wooden_bowl_01", "potted_plant_01", "metal_stool_01",
               "coffee_table_round_01", "vintage_electric_kettle", "wooden_bookshelf_worn", "office_notepads", "stationery_supplies",
               "desk_lamp_arm_01", "potted_plant_02", "clipboard", "medical_box", "painted_wooden_cabinet", "plastic_container",
               "multi_cleaner_bottle", "vintage_cabinet_01"]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "pleinsud-assets"}), timeout=60) as r:
        return r.read()


def fetch(aid):
    d = os.path.join(OUT, aid)
    meta = json.loads(get("https://api.polyhaven.com/files/" + aid))["gltf"]["1k"]["gltf"]
    os.makedirs(d, exist_ok=True)
    name = meta["url"].rsplit("/", 1)[1]
    open(os.path.join(d, name), "wb").write(get(meta["url"]))
    for rel, inc in meta.get("include", {}).items():
        p = os.path.join(d, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "wb").write(get(inc["url"]))
    return name


if __name__ == "__main__":
    for a in (sys.argv[1:] or SHOP_MODELS):
        try:
            print(a, fetch(a))
        except Exception as e:
            print("ECHEC", a, e)
