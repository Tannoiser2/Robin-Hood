class_name Mappa
extends RefCounted
## Dati fissi del tabellone: spazi, adiacenze, fiumi, strade dei Carri, posizioni sul tabellone.

const COMUNI := ["retford", "blyth", "tuxford", "newark", "mansfield", "bingham", "remston"]
const FORESTE := ["shire", "southwell"]
const NOTT := "nottingham"
const OLLERTON := "ollerton"
## Spazi in cui possono stare i pezzi (Ollerton solo per l'Accampamento della Grande Quercia).
const SPAZI := ["retford", "blyth", "tuxford", "newark", "mansfield", "nottingham", "bingham", "remston", "shire", "southwell"]

const NOMI := {
	"retford": "Retford", "blyth": "Blyth", "tuxford": "Tuxford", "newark": "Newark",
	"mansfield": "Mansfield", "nottingham": "Nottingham", "bingham": "Bingham", "remston": "Remston",
	"shire": "Shire Wood", "southwell": "Southwell Forest", "ollerton": "Collina di Ollerton",
}
const BREVI := {
	"retford": "Retford", "blyth": "Blyth", "tuxford": "Tuxford", "newark": "Newark",
	"mansfield": "Mansfield", "nottingham": "Nottingham", "bingham": "Bingham", "remston": "Remston",
	"shire": "Shire Wood", "southwell": "Southwell", "ollerton": "Ollerton",
}

## Confini grigi (terra) e ponti stampati: adiacenza normale.
const ADIACENZE := [
	["nottingham", "mansfield"], ["nottingham", "shire"], ["nottingham", "southwell"],
	["shire", "mansfield"], ["shire", "blyth"], ["shire", "southwell"],
	["southwell", "tuxford"], ["blyth", "tuxford"], ["tuxford", "retford"],
	["tuxford", "newark"], ["mansfield", "remston"], ["remston", "bingham"],
]
## Confini di Fiume senza ponte (dove si può mettere il segnalino Ponte).
const FIUMI := [
	["retford", "blyth"], ["retford", "newark"], ["southwell", "newark"], ["southwell", "bingham"],
	["nottingham", "bingham"], ["nottingham", "remston"], ["newark", "bingham"],
]
## Confini di Fiume con il ponte stampato (contano per "adiacente a un Fiume").
const FIUMI_CON_PONTE := [["tuxford", "newark"], ["mansfield", "remston"]]

## Strada: lo spazio successivo verso Nottingham.
const STRADA := {
	"retford": "tuxford", "blyth": "tuxford", "newark": "tuxford", "tuxford": "southwell",
	"southwell": "nottingham", "bingham": "remston", "remston": "mansfield",
	"mansfield": "shire", "shire": "nottingham",
}

## Posizioni (0..1) sul tabellone originale 5100x6600.
## "c" = centro del gruppo di pezzi, "m" = casella del segnalino Sottomesso/In Rivolta.
const POS := {
	"retford": {"c": Vector2(0.545, 0.175), "m": Vector2(0.6157, 0.1298)},
	"blyth": {"c": Vector2(0.385, 0.300), "m": Vector2(0.4727, 0.2527)},
	"tuxford": {"c": Vector2(0.545, 0.432), "m": Vector2(0.6202, 0.3839)},
	"newark": {"c": Vector2(0.735, 0.545), "m": Vector2(0.7333, 0.4808)},
	"mansfield": {"c": Vector2(0.235, 0.600), "m": Vector2(0.2339, 0.5324)},
	"nottingham": {"c": Vector2(0.370, 0.574), "m": Vector2(0.370, 0.574)},
	"bingham": {"c": Vector2(0.475, 0.700), "m": Vector2(0.5831, 0.6820)},
	"remston": {"c": Vector2(0.270, 0.755), "m": Vector2(0.3792, 0.7358)},
	"shire": {"c": Vector2(0.355, 0.475), "m": Vector2(0.365, 0.436)},
	"southwell": {"c": Vector2(0.520, 0.600), "m": Vector2(0.5216, 0.5545)},
	"ollerton": {"c": Vector2(0.490, 0.4485), "m": Vector2(0.490, 0.4485)},
}
## Caselle fisse del tabellone.
const TRACCIATO_X := 0.102
const TRACCIATO_Y := {7: 0.1655, 6: 0.2133, 5: 0.2618, 4: 0.3121, 3: 0.3618, 2: 0.4103, 1: 0.4606,
	-1: 0.5091, -2: 0.5576, -3: 0.6079, -4: 0.6564, -5: 0.7061, -6: 0.7545, -7: 0.8042}
const PRIGIONE := Vector2(0.865, 0.170)
const CARRI_USATI := Vector2(0.212, 0.280)
const INIZIATIVA := {"singolo": Vector2(0.737, 0.840), "evento": Vector2(0.824, 0.840), "pd": Vector2(0.906, 0.840)}
const IDONEO := {"primo": Vector2(0.784, 0.917), "secondo": Vector2(0.871, 0.917)}
const ISPEZIONE := [Vector2(0.824, 0.4455), Vector2(0.824, 0.494), Vector2(0.824, 0.541), Vector2(0.824, 0.588), Vector2(0.824, 0.633)]

static func nome(s: String) -> String:
	return NOMI.get(s, s)

static func is_comune(s: String) -> bool:
	return s in COMUNI

static func is_foresta(s: String) -> bool:
	return s in FORESTE

static func _coppia(lista: Array, a: String, b: String) -> bool:
	for c in lista:
		if (c[0] == a and c[1] == b) or (c[0] == b and c[1] == a):
			return true
	return false

## Adiacenza; ponte = confine del segnalino Ponte (o []), quercia = Grande Quercia giocata, per_rh = vale per il giocatore Robin Hood.
static func adiacenti(a: String, b: String, ponte: Array = [], quercia := false, per_rh := false) -> bool:
	if a == b or a == OLLERTON or b == OLLERTON:
		return false
	if _coppia(ADIACENZE, a, b):
		return true
	if ponte.size() == 2 and ((ponte[0] == a and ponte[1] == b) or (ponte[0] == b and ponte[1] == a)):
		return true
	if quercia and per_rh:
		if (a == "shire" and b == "tuxford") or (a == "tuxford" and b == "shire"):
			return true
		if (a == "southwell" and b == "blyth") or (a == "blyth" and b == "southwell"):
			return true
	return false

static func vicini(a: String, ponte: Array = [], quercia := false, per_rh := false) -> Array:
	var r := []
	for s in SPAZI:
		if adiacenti(a, s, ponte, quercia, per_rh):
			r.append(s)
	return r

## Spazi che toccano un Fiume (per Barche e Ponti).
static func lungo_fiume(s: String) -> bool:
	for c in FIUMI + FIUMI_CON_PONTE:
		if c[0] == s or c[1] == s:
			return true
	return false

## Distanza in passi di strada da Nottingham.
static func passi_strada(s: String) -> int:
	var n := 0
	var x := s
	while x != NOTT and STRADA.has(x) and n < 10:
		x = STRADA[x]
		n += 1
	return n
