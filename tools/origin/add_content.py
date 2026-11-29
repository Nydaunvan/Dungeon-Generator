"""Ajoute (sans reformater) les clés « content » du Donjon d'Origine à data/lang/fr.json et en.json (fin de la section content)."""
import json
K = {
 "content.les_caves_superieures": ("Les Caves Supérieures", "The Upper Caves"),
 "content.la_crypte_profonde": ("La Crypte Profonde", "The Deep Crypt"),
 "content.les_ruines_oubliees": ("Les Ruines Oubliées", "The Forgotten Ruins"),
 "content.le_temple_des_murmures": ("Le Temple des Murmures", "The Temple of Whispers"),
 "content.les_galeries_de_givre": ("Les Galeries de Givre", "The Frost Galleries"),
 "content.la_forge_de_cendre": ("La Forge de Cendre", "The Ash Forge"),
 "content.le_sanctuaire_d_atlas_noir": ("Le Sanctuaire d'Atlas Noir", "The Sanctuary of Atlas Noir"),
 "content.les_sept_sceaux_d_atlas_noir": ("Les Sept Sceaux d'Atlas Noir", "The Seven Seals of Atlas Noir"),
 "content.cle_du_niveau_1": ("Clé du niveau 1", "Level 1 key"),
 "content.cle_du_niveau_7": ("Clé du niveau 7", "Level 7 key"),
 "content.brasero_i": ("Brasero I", "Brazier I"),
 "content.brasero_ii": ("Brasero II", "Brazier II"),
 "content.brasero_iii": ("Brasero III", "Brazier III"),
 "content.page_i": ("Page I", "Page I"),
 "content.page_ii": ("Page II", "Page II"),
 "content.page_iii": ("Page III", "Page III"),
 "content.gardien_i": ("Gardien I", "Guardian I"),
 "content.gardien_ii": ("Gardien II", "Guardian II"),
 "content.gardien_iii": ("Gardien III", "Guardian III"),
 "content.rune_de_flammes": ("Rune de flammes", "Rune of flames"),
}
fr = json.load(open("data/lang/fr.json", encoding="utf-8"))["content"]
for lang, idx in (("fr", 0), ("en", 1)):
    p = f"data/lang/{lang}.json"
    s = open(p, encoding="utf-8").read()
    cur = json.loads(s)["content"]
    new = [f'  {json.dumps(k, ensure_ascii=False)}: {json.dumps(v[idx], ensure_ascii=False)}' for k, v in K.items() if k not in cur]
    if new:
        end = s.rindex('\n }\n}')
        s = s[:end] + ",\n" + ",\n".join(new) + s[end:]
    open(p, "w", encoding="utf-8").write(s)
    json.loads(s)
print("OK", len(K), "clés")
