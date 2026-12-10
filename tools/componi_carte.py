#!/usr/bin/env python3
"""Ricompone in italiano le carte del modulo TTS di A Gest of Robin Hood.

Tiene l'illustrazione, la cornice, il numero di Carri e lo scudo della Difesa; riscrive il titolo
nel cartiglio e i testi nei due riquadri (chiaro = Robin Hood, verde = Sceriffo) con i testi
italiani di assets/dati/carte.json.

Uso: python3 tools/componi_carte.py <cartella con i ritagli E00..E31.png T00..T11.png> <cartella font>
Scrive assets/img/carte/E01..E32.webp, T01..T12.webp (larghi 700 pixel).
"""
import json, os, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SRC = sys.argv[1]
FONTS = sys.argv[2]
OUT = os.path.join(R, 'assets/img/carte')
os.makedirs(OUT, exist_ok=True)
dati = json.load(open(os.path.join(R, 'assets/dati/carte.json'), encoding='utf-8'))

F_TIT = os.path.join(FONTS, 'UncialAntiqua-Regular.ttf')
F_SUB = os.path.join(FONTS, 'IMFeENit28P.ttf')
F_TXT = os.path.join(FONTS, 'Alegreya%5Bwght%5D.ttf')
INK = (38, 28, 18)
CREAM = (243, 236, 216)
random.seed(7)


def mediana(im, box, chiaro):
    px = []
    x0, y0, x1, y1 = box
    for y in range(y0, y1, 3):
        for x in range(x0, x1, 3):
            c = im.getpixel((x, y))
            b = sum(c) / 3
            if (chiaro and b > 170) or (not chiaro and 50 < b < 115):
                px.append(c)
    if not px:
        return (225, 214, 192) if chiaro else (74, 88, 64)
    px.sort(key=lambda c: sum(c))
    return px[len(px) // 2]


def riempi(im, box, colore):
    """Copre il vecchio testo con il colore del riquadro e una leggera grana di carta."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    pezza = Image.new('RGB', (w, h), colore)
    grana = Image.effect_noise((w, h), 10).convert('L').filter(ImageFilter.GaussianBlur(0.8))
    pezza = Image.composite(pezza.point(lambda v: min(255, v + 6)), pezza.point(lambda v: max(0, v - 6)), grana)
    im.paste(pezza, (x0, y0))


def copri_riquadro(im, top, bot, chiaro):
    col = mediana(im, (120, top + 10, 700, bot - 10), chiaro)
    # fascia centrale per tutta l'altezza, fascia larga lontano dagli angoli decorati
    riempi(im, (128, top, 700, bot), col)
    riempi(im, (74, top + 26, 754, bot - 26), col)
    return col


def a_capo(d, testo, font, larg):
    righe = []
    for par in testo.split('\n'):
        parole = par.split(' ')
        riga = ''
        for p in parole:
            prova = (riga + ' ' + p).strip()
            if d.textlength(prova, font=font) <= larg:
                riga = prova
            else:
                if riga:
                    righe.append(riga)
                riga = p
        righe.append(riga)
    return righe


def scrivi_riquadro(im, top, bot, sottotitolo, testo, colore):
    d = ImageDraw.Draw(im)
    larg = 620
    alto = bot - top - 24
    for size in range(36, 15, -1):
        fs = ImageFont.truetype(F_SUB, int(size * 1.02))
        ft = ImageFont.truetype(F_TXT, size)
        rs = a_capo(d, sottotitolo, fs, larg) if sottotitolo else []
        rt = a_capo(d, testo, ft, larg)
        lh = int(size * 1.18)
        tot = len(rs) * lh + (8 if rs else 0) + len(rt) * lh
        if tot <= alto:
            break
    y = top + 12 + (alto - tot) // 2
    for r in rs:
        w = d.textlength(r, font=fs)
        d.text((413 - w / 2, y), r, font=fs, fill=colore)
        y += lh
    if rs:
        y += 8
    for r in rt:
        w = d.textlength(r, font=ft)
        d.text((413 - w / 2, y), r, font=ft, fill=colore)
        y += lh


def scrivi_titolo(im, titolo, y0=70, y1=124, xa=123, xb=703):
    col = mediana(im, (150, y0 + 4, 680, y1 - 4), True)
    riempi(im, (xa, y0 + 2, xb, y1 - 2), col)
    d = ImageDraw.Draw(im)
    t = titolo.upper()
    for size in range(44, 18, -1):
        f = ImageFont.truetype(F_TIT, size)
        if d.textlength(t, font=f) <= 530:
            break
    bb = d.textbbox((0, 0), t, font=f)
    w = bb[2] - bb[0]
    h = bb[3] - bb[1]
    d.text((413 - w / 2 - bb[0], (y0 + y1) / 2 - h / 2 - bb[1]), t, font=f, fill=(44, 30, 20))


def salva(im, nome):
    im = im.resize((700, int(700 * im.height / im.width)), Image.LANCZOS)
    im.save(os.path.join(OUT, nome + '.webp'), quality=84, method=6)


for c in dati['eventi']:
    n = c['id']
    im = Image.open(os.path.join(SRC, 'E%02d.png' % (n - 1))).convert('RGB')
    scrivi_titolo(im, c['titolo'])
    if c['tipo'] == 'regolare':
        col = copri_riquadro(im, 800, 1066, True)
        scrivi_riquadro(im, 800, 1066, c['u_titolo'], c['u_testo'], INK)
        copri_riquadro(im, 1086, 1342, False)
        scrivi_riquadro(im, 1086, 1342, c['s_titolo'], c['s_testo'], CREAM)
    elif c['tipo'] == 'fortuna':
        copri_riquadro(im, 884, 1342, True)
        scrivi_riquadro(im, 884, 1342, c['u_titolo'], c['u_testo'], INK)
    else:
        copri_riquadro(im, 800, 1342, True)
        scrivi_riquadro(im, 800, 1342, '', c['u_testo'], INK)
    salva(im, 'E%02d' % n)

for c in dati['viaggiatori']:
    n = c['id']
    im = Image.open(os.path.join(SRC, 'T%02d.png' % (n - 1))).convert('RGB')
    scrivi_titolo(im, c['titolo'], 66, 120, 116, 716)
    if 's_testo' not in c:
        copri_riquadro(im, 808, 1342, True)
        scrivi_riquadro(im, 808, 1342, c['u_titolo'], c['u_testo'], INK)
    else:
        cut = 1010 if n in (9, 10, 11) else 1060
        copri_riquadro(im, 808, cut, True)
        scrivi_riquadro(im, 808, cut, c['u_titolo'], c['u_testo'], INK)
        copri_riquadro(im, cut + 20, 1342, False)
        scrivi_riquadro(im, cut + 20, 1342, c['s_titolo'], c['s_testo'], CREAM)
    salva(im, 'T%02d' % n)
print('carte scritte in', OUT)
