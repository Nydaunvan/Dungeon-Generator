#!/usr/bin/env python3
"""Ajoute des clés à data/lang/fr.json et en.json SANS reformater les fichiers (insertion textuelle en fin de la section « ui »).
Usage : python3 tools/add_lang.py chemin/vers/module.py   (le module définit un dict K = {clé: [texte français, texte anglais]}).
Une clé déjà présente est mise à jour sur place."""
import importlib.util, json, re, sys
spec = importlib.util.spec_from_file_location('k', sys.argv[1]); mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
for lang, idx in (('fr', 0), ('en', 1)):
    p = f'data/lang/{lang}.json'
    s = open(p, encoding='utf-8').read()
    cur = json.loads(s)['ui']
    new = []
    for k, v in mod.K.items():
        line = json.dumps(v[idx], ensure_ascii=False)
        if k in cur:
            pat = re.compile(r'^  ' + re.escape(json.dumps(k, ensure_ascii=False)) + r': .*?(,?)$', re.M)
            s, n = pat.subn(lambda m: '  ' + json.dumps(k, ensure_ascii=False) + ': ' + line + m.group(1), s, count=1)
            assert n == 1, k
        else:
            new.append('  ' + json.dumps(k, ensure_ascii=False) + ': ' + line)
    if new:
        end = s.index('\n },\n "content"')
        s = s[:end] + ',\n' + ',\n'.join(new) + s[end:]
    open(p, 'w', encoding='utf-8').write(s)
    json.loads(s)
print('OK', len(mod.K), 'clés')
