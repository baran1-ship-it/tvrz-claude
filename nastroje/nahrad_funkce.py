# Nahradí celé funkce v .gd souboru: python3 nahrad_funkce.py soubor.gd nove_funkce.gd
import sys, re
src = open(sys.argv[1]).read()
new = open(sys.argv[2]).read()
def split(text):
    # vrací seznam (jmeno, blok) pro top-level funkce
    idx = [m.start() for m in re.finditer(r'^func ', text, re.M)]
    out = []
    for i, s in enumerate(idx):
        e = idx[i+1] if i+1 < len(idx) else len(text)
        # blok končí před komentářovou sekcí "# ===" nebo dalšími top-level věcmi
        blok = text[s:e]
        m = re.search(r'\n(?=# ===|[a-z_]+ :?=|var |const |signal )', blok)
        name = re.match(r'func (\w+)', blok).group(1)
        out.append((name, s, e))
    return out
nove = {n: new[s:e] for n, s, e in split(new)}
res = src
for n, blok in nove.items():
    cur = {x: (s, e) for x, s, e in split(res)}
    if n in cur:
        s, e = cur[n]
        # zachovat oddělovací sekce za funkcí
        stary = res[s:e]
        m = re.search(r'\n(# =+\n#.*\n# =+\n)', stary)
        tail = stary[m.start()+1:] if m else ''
        res = res[:s] + blok.rstrip('\n') + '\n\n' + tail + res[e:]
    else:
        res = res.rstrip('\n') + '\n\n' + blok.rstrip('\n') + '\n'
    print(('nahrazeno ' if n in cur else 'přidáno ') + n)
open(sys.argv[1], 'w').write(res)
