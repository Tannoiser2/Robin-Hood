#!/usr/bin/env python3
"""Traduce in italiano le scritte del tabellone originale (5100x6600) mantenendo la grafica:
cancella le scritte inglesi ricostruendo lo sfondo (inpainting) e scrive i testi italiani con
caratteri simili (gotico per i titoli, IM Fell per le didascalie).

Uso: python3 tools/traduci_tabellone.py <tabellone originale> <cartella font>
Scrive assets/img/tabellone.webp (2550x3300) e tabellone_piccolo.webp (1020x1320).
"""
import os, sys, math
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont

Image.MAX_IMAGE_PIXELS = None
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SRC, FONTS = sys.argv[1], sys.argv[2]
im = Image.open(SRC).convert('RGB')
W, H = im.size
arr = np.array(im)

GOT = os.path.join(FONTS, 'UnifrakturMaguntia-Book.ttf')
FELL = os.path.join(FONTS, 'IMFeENrm28P.ttf')
FELL_SC = os.path.join(FONTS, 'IMFeENsc28P.ttf')
ROSSO = (139, 29, 29)
BRUNO = (58, 46, 34)


def cancella(box, soglia=70, dilata=5):
    """Ricostruisce lo sfondo dove ci sono scritte (pixel lontani dal colore mediano del riquadro)."""
    global arr
    x0, y0, x1, y1 = box
    reg = arr[y0:y1, x0:x1].astype(np.int32)
    med = np.median(reg.reshape(-1, 3), axis=0)
    diff = np.abs(reg - med).sum(axis=2)
    mask = (diff > soglia).astype(np.uint8) * 255
    mask = cv2.dilate(mask, np.ones((dilata, dilata), np.uint8), iterations=2)
    full = np.zeros(arr.shape[:2], np.uint8)
    full[y0:y1, x0:x1] = mask
    pad = 40
    a0, b0 = max(0, x0 - pad), max(0, y0 - pad)
    a1, b1 = min(W, x1 + pad), min(H, y1 + pad)
    sub = cv2.inpaint(np.ascontiguousarray(arr[b0:b1, a0:a1]), full[b0:b1, a0:a1], 9, cv2.INPAINT_TELEA)
    arr[b0:b1, a0:a1] = sub


def scrivi(img, box, righe, font, colore, angolo=0.0, iniziale_rossa=False, interlinea=1.12, massimo=400):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    d = ImageDraw.Draw(img)
    for size in range(massimo, 10, -2):
        f = ImageFont.truetype(font, size)
        lh = size * interlinea
        larg = max(d.textlength(r, font=f) for r in righe)
        if larg <= w * 0.96 and lh * len(righe) <= h * 1.02:
            break
    strato = Image.new('RGBA', (w * 2, h * 2), (0, 0, 0, 0))
    ds = ImageDraw.Draw(strato)
    tot = lh * len(righe)
    y = h - tot / 2 + (lh - size) / 2 - size * 0.12
    for r in righe:
        tw = ds.textlength(r, font=f)
        x = w - tw / 2
        if iniziale_rossa and r:
            ds.text((x, y), r[0], font=f, fill=ROSSO + (255,))
            x += ds.textlength(r[0], font=f)
            ds.text((x, y), r[1:], font=f, fill=colore + (255,))
        else:
            ds.text((x, y), r, font=f, fill=colore + (255,))
        y += lh
    if angolo:
        strato = strato.rotate(angolo, resample=Image.BICUBIC, center=(w, h))
    img.paste(strato, (x0 - w // 2, y0 - h // 2), strato)


# --- regioni: (riquadro da cancellare, riquadro del testo, righe, font, colore, angolo, iniziale rossa, soglia)
REG = [
    ((170, 625, 770, 830), (190, 650, 750, 810), ['GIUSTIZIA'], FELL_SC, (78, 98, 64), -9, False, 55),
    ((205, 6075, 725, 6240), (215, 6085, 715, 6230), ['ORDINE'], FELL_SC, (70, 84, 94), -8, False, 55),
    ((800, 1605, 1395, 1700), (805, 1600, 1390, 1705), ['Carri Usati'], GOT, BRUNO, 0, True, 70),
    ((4120, 375, 4560, 515), (4060, 370, 4600, 520), ['Prigione'], GOT, ROSSO, 0, False, 70),
    ((4015, 1228, 4865, 1540), (4030, 1235, 4850, 1300), ['Ispezione Reale ~ Fase della Furbizia:'], FELL, ROSSO, 0, False, 60),
    ((0, 0, 0, 0), (4030, 1310, 4850, 1535), ['Robin Hood torna dalla Prigione ai', 'Disponibili, poi torna ai Disponibili', 'metà (per difetto) degli altri Allegri', 'Compari in Prigione.'], FELL, BRUNO, 0, False, 60),
    ((4160, 2830, 4900, 2950), (4160, 2830, 4900, 2950), ['Ispezione Reale'], GOT, ROSSO, 0, False, 60),
    ((4140, 3030, 4345, 3110), (4140, 3030, 4345, 3110), ['Disordini'], FELL, BRUNO, 0, False, 60),
    ((4140, 3358, 4345, 3436), (4140, 3358, 4345, 3436), ['Furbizia'], FELL, BRUNO, 0, False, 60),
    ((4125, 3664, 4372, 3742), (4135, 3664, 4362, 3742), ['Governo'], FELL, BRUNO, 0, False, 60),
    ((4120, 3970, 4380, 4060), (4130, 3975, 4370, 4055), ['Rischieramento'], FELL, BRUNO, 0, False, 60),
    ((4150, 4286, 4345, 4365), (4140, 4286, 4355, 4365), ['Ripristino?'], FELL, BRUNO, 0, False, 60),
    ((3870, 5215, 4470, 5335), (3870, 5215, 4470, 5335), ['Iniziativa'], GOT, (45, 70, 40), 0, True, 60),
    ((3700, 5435, 4015, 5580), (3705, 5440, 4010, 5575), ['PIANO', 'SINGOLO'], FELL_SC, BRUNO, 0, False, 60),
    ((4028, 5435, 4322, 5525), (4030, 5435, 4320, 5525), ['EVENTO'], FELL_SC, BRUNO, 0, False, 60),
    ((4360, 5390, 4640, 5535), (4365, 5395, 4635, 5530), ['PIANI E', 'AZIONI'], FELL_SC, BRUNO, 0, False, 60),
    ((3700, 5738, 4665, 5992), (3725, 5810, 4570, 5980), ['Se passa, Robin Hood prende 1 Scellino,', 'lo Sceriffo gli Scellini', 'indicati nella casella.'], FELL, ROSSO, 0, False, 60),
    ((3880, 6115, 4180, 6268), (3885, 6120, 4175, 6262), ['PRIMO', 'DISPONIBILE'], FELL_SC, BRUNO, 0, False, 60),
    ((4312, 6082, 4590, 6228), (4317, 6088, 4585, 6222), ['SECONDO', 'DISPONIBILE'], FELL_SC, BRUNO, 0, False, 60),
]
# scritta PASSIVE nelle caselle dei Comuni
M = {'retford': (0.6235, 0.128), 'blyth': (0.4706, 0.247), 'tuxford': (0.6235, 0.378), 'newark': (0.7330, 0.478),
     'mansfield': (0.2350, 0.519), 'bingham': (0.5820, 0.683), 'remston': (0.3800, 0.737)}

for r in REG:
    if r[0][2] > 0:
        cancella(r[0], r[7])
# la scritta PASSIVE si cerca con un modello ritagliato dalla casella di Retford
orig = np.array(Image.open(SRC).convert('L'))
modello = orig[905:960, 3040:3240]
posti = {}
for k, (u, v) in M.items():
    cx, cy = int(u * W), int(v * H)
    x0, y0 = cx - 320, cy - 260
    fin = orig[y0:cy + 320, x0:cx + 320]
    res = cv2.matchTemplate(fin, modello, cv2.TM_CCOEFF_NORMED)
    _, mv, _, ml = cv2.minMaxLoc(res)
    px, py = x0 + ml[0], y0 + ml[1]
    posti[k] = (px, py)
    print(k, 'PASSIVE a', px, py, round(mv, 2))
    cancella((px - 6, py - 4, px + 206, py + 59), 55, 3)

img = Image.fromarray(arr)
for r in REG:
    scrivi(img, r[1], r[2], r[3], r[4], r[5], r[6])
for k, (px, py) in posti.items():
    scrivi(img, (px - 4, py - 2, px + 204, py + 57), ['PASSIVO'], FELL_SC, (120, 110, 95))

out = os.path.join(R, 'assets/img')
img.resize((2550, 3300), Image.LANCZOS).save(os.path.join(out, 'tabellone.webp'), quality=86, method=6)
img.resize((1020, 1320), Image.LANCZOS).save(os.path.join(out, 'tabellone_piccolo.webp'), quality=82)
img.save('/tmp/tabellone_it.png')
print('tabellone tradotto')
