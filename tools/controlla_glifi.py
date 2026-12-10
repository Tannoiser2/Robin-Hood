#!/usr/bin/env python3
"""Controlla che ogni carattere usato nei testi del gioco esista nei font (niente quadratini).
Uso: python3 tools/controlla_glifi.py
"""
import glob, json, os, re, sys
from fontTools.ttLib import TTFont

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
testi = []
for f in glob.glob(R + '/scripts/*.gd'):
    src = open(f, encoding='utf-8').read()
    src = '\n'.join(l for l in src.splitlines() if not l.strip().startswith('#'))
    testi += [t.replace('\\n', ' ').replace('\\"', '"') for t in re.findall(r'"((?:[^"\\]|\\.)*)"', src)]
    testi += re.findall(r'"""(.*?)"""', src, re.S)
d = json.load(open(R + '/assets/dati/carte.json', encoding='utf-8'))
for c in d['eventi'] + d['viaggiatori']:
    testi += [str(v) for v in c.values()]
for f in [R + '/web/js/telefono.js', R + '/web/shell.html', R + '/web/telefono.html']:
    src = open(f, encoding='utf-8').read()
    src = re.sub(r'(?m)^\s*//[^\n]*', '', src)
    src = re.sub(r'<style>.*?</style>', '', src, flags=re.S)
    src = re.sub(r'<script.*?</script>', '', src, flags=re.S) if f.endswith('.html') else src
    testi += re.findall(r"'((?:[^'\\]|\\.)*)'", src)
    testi += re.findall(r'>([^<>{}]+)<', src)
caratteri = set(''.join(testi)) - set('\n\t\r')
errori = 0
for font in ['AlegreyaSans-Medium.ttf', 'AlegreyaSans-Bold.ttf', 'AlegreyaSC-Bold.ttf', 'Alegreya.ttf']:
    cmap = TTFont(R + '/assets/font/' + font).getBestCmap()
    manca = sorted(ch for ch in caratteri if ord(ch) not in cmap and ord(ch) > 31)
    if manca:
        print(f'{font}: mancano {"".join(manca)!r} ' + ' '.join(f'U+{ord(c):04X}' for c in manca))
        errori += 1
    else:
        print(f'{font}: tutti i {len(caratteri)} caratteri presenti')
# titoli in onciale: solo lettere, cifre e punteggiatura semplice
cmap = TTFont(R + '/assets/font/UncialAntiqua-Regular.ttf').getBestCmap()
tit = set("Un'Impresa di Robin Hood Regolamento Lo Sceriffo Robin Hood àèéìòù")
manca = [c for c in tit if ord(c) not in cmap]
print('UncialAntiqua:', 'ok' if not manca else 'mancano ' + ''.join(manca))
sys.exit(1 if errori else 0)
