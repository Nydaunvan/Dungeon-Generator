"""Fusionne le donjon construit par tools/build_origin.gd dans data/default_config.json (niveaux, titre, groupe) :
python3 tools/origin/merge.py /chemin/origin_levels.json   (le format du fichier reste identique octet pour octet)"""
import json, sys, os
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
cfg_path = os.path.join(root, "data", "default_config.json")

def clean(v):
    if isinstance(v, float) and v == int(v):
        return int(v)
    if isinstance(v, dict):
        return {k: clean(x) for k, x in v.items()}
    if isinstance(v, list):
        return [clean(x) for x in v]
    return v

built = clean(json.load(open(sys.argv[1], encoding="utf-8")))
cfg = json.load(open(cfg_path, encoding="utf-8"))
cfg["title"] = built["title"]
cfg["levels"] = built["levels"]
cfg["party"] = built["party"]
open(cfg_path, "w", encoding="utf-8").write(json.dumps(cfg, ensure_ascii=False, indent=1) + "\n")
print("OK : %d niveaux, titre « %s »" % (len(cfg["levels"]), cfg["title"]))
