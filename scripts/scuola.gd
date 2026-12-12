class_name Scuola
extends RefCounted
## Scuola di strategia: situazioni di gioco preparate sul tabellone, ciascuna con una domanda e tre
## risposte. Ogni risposta è spiegata (perché funziona o perché è un errore) e il suo esito si vede
## sulla mappa. Quattro lezioni per Robin Hood e quattro per lo Sceriffo.

var lezione := 0
var scelta := -1

## Formato di una situazione:
##   sp: {spazio: {h, r, sc, acc, st, carri}}  (gli spazi non elencati restano vuoti con lo stato iniziale)
##   rh: [dove, nascosto], soldi: [rh, sh], favore, isp: carte all'Ispezione, primo
## Ogni opzione: {t: testo, voto: 2 giusta / 1 discreta / 0 errore, perche, dopo: modifiche al tabellone}
const LEZIONI := [
	{
		"lato": "rh", "titolo": "Contare i Disordini",
		"situazione": "La prossima carta è l'Ispezione Reale. Il Favore è a Ordine 1. I Comuni Sottomessi sono 5: Retford, Blyth, Newark, Mansfield, Bingham. Hai 4 Scellini, Robin Hood e un Compare sono a Retford, dove non ci sono Scagnozzi. Che cosa fai con il tuo ultimo turno?",
		"stato": {"sp": {"retford": {"h": 1, "st": "sub"}, "blyth": {"sc": 1, "st": "sub"}, "newark": {"sc": 1, "st": "sub"}, "mansfield": {"sc": 2, "st": "sub"}, "bingham": {"sc": 1, "st": "sub"}, "tuxford": {"st": "riv"}, "remston": {"st": "riv", "h": 1}, "shire": {"h": 2, "acc": 1}, "nottingham": {"sc": 3}},
			"rh": ["retford", true], "soldi": [4, 6], "favore": -1, "isp": 1},
		"opzioni": [
			{"t": "Donare a Retford (2 Scellini): Retford passa In Rivolta.", "voto": 2,
			 "perche": "Esatto. Con 5 Comuni Sottomessi l'Ispezione sposterebbe il Favore di un passo verso l'Ordine; con 4 lo sposta di un passo verso la Giustizia. Una sola Donazione vale quindi due passi di Favore, più di qualunque Rapina. Retford è il posto giusto perché non ci sono Scagnozzi: i Compari sono almeno quanti gli Scagnozzi.",
			 "dopo": {"sp": {"retford": {"st": "riv"}}, "soldi": [2, 6], "favore": 1}},
			{"t": "Rapinare un Viaggiatore a Blyth per fare Scellini.", "voto": 0,
			 "perche": "Gli Scellini servono, ma qui non cambiano il conto dei Comuni: restano 5 Sottomessi e all'Ispezione il Favore scende verso l'Ordine. Prima di un'Ispezione la domanda da farsi è sempre «quanti Comuni Sottomessi ci saranno?»",
			 "dopo": {"favore": -2}},
			{"t": "Reclutare a Shire Wood, dove c'è l'Accampamento.", "voto": 0,
			 "perche": "Crescere è utile a lungo termine, ma l'Ispezione arriva subito e conta solo i Comuni Sottomessi: con 5 il Favore va verso l'Ordine. I Compari nuovi non spostano nulla adesso.",
			 "dopo": {"sp": {"shire": {"h": 4}}, "favore": -2}},
		],
		"lezione": "Prima di ogni Ispezione conta i Comuni Sottomessi. Le soglie sono 5 o più (Ordine), 3-4 (un passo di Giustizia), 1-2 (due passi), 0 (tre passi). Passare da 5 a 4 è il colpo più forte di tutta la partita.",
	},
	{
		"lato": "rh", "titolo": "Rapinare: fare i conti",
		"situazione": "In Southwell Forest ci sono 2 Scagnozzi con un Carro coperto (può essere una Trappola, Difesa 2). Lì hai 3 Compari Nascosti e Robin Hood Nascosto. A Bingham (Sottomesso) c'è un Compare con 1 Scagnozzo. Quale Rapina scegli?",
		"stato": {"sp": {"southwell": {"h": 3, "sc": 2, "carri": [{"t": "tri", "riv": false}]}, "bingham": {"h": 1, "sc": 1, "st": "sub"}, "nottingham": {"sc": 3}, "shire": {"h": 1, "acc": 1}},
			"rh": ["southwell", true], "soldi": [3, 7], "favore": 1, "isp": 4},
		"opzioni": [
			{"t": "Il Carro di Southwell con i 3 Compari, Robin Hood resta Nascosto.", "voto": 2,
			 "perche": "Buon calcolo. Forza 3 contro 2 Scagnozzi: in Foresta si tira il dado verde (-1, -1, 0, +1, +2, +3). Contro un Carro normale serve 0 o più: 4 facce su 6 (67%). Contro una Trappola serve +2: 33%. Un Tributo Rapinato dà 2 Scellini e un passo di Giustizia. E soprattutto Robin Hood resta Nascosto: se il Carro fosse una Trappola i rapinatori finirebbero in Prigione, ma il capo no.",
			 "dopo": {"sp": {"southwell": {"h": 0, "r": 3, "carri": []}}, "soldi": [5, 7], "favore": 2}},
			{"t": "Il Carro di Southwell con i 3 Compari e anche Robin Hood.", "voto": 1,
			 "perche": "Con forza 4 il Carro normale cade sempre (100%) e la Trappola al 50%. Ma Robin Hood si Rivela in uno spazio con 2 Scagnozzi: in Foresta la Cattura toglie un pezzo per Scagnozzo, quindi lo Sceriffo può prendere lui e un Compare. E se il Carro è una Trappola e la Rapina fallisce, tutti i rapinatori vanno in Prigione, Robin Hood compreso: rischio troppo alto.",
			 "dopo": {"sp": {"southwell": {"h": 0, "r": 3, "carri": []}}, "rh": ["southwell", false], "soldi": [5, 7], "favore": 2}},
			{"t": "Il Viaggiatore di Bingham con il Compare.", "voto": 0,
			 "perche": "Bingham è Sottomesso: si tira il dado bianco (-2, -1, -1, 0, +1, +2). Forza 1 contro 1 Scagnozzo: anche con un Viaggiatore di Difesa 0 serve +1 o più, 2 facce su 6 (33%), e con Difesa 1 o 2 le probabilità calano ancora. È la Rapina peggiore della lista.",
			 "dopo": {"sp": {"bingham": {"h": 0, "r": 1}}}},
		],
		"lezione": "Una Rapina riesce se pezzi + dado superano Scagnozzi + Difesa. Dado verde nelle Foreste e nei Comuni In Rivolta (in media +0,7), bianco nei Sottomessi e a Nottingham (in media -0,2). Rapina dove il dado è verde e non mettere Robin Hood in gioco quando gli Scagnozzi possono Catturarlo subito.",
	},
	{
		"lato": "rh", "titolo": "L'Iniziativa salva Robin Hood",
		"situazione": "Robin Hood è Rivelato a Mansfield, dove ci sono 2 Scagnozzi. Sei Primo Disponibile. La carta Evento non ti serve. Lo Sceriffo, appena potrà agire, Catturerà Robin Hood. Che cosa scegli?",
		"stato": {"sp": {"mansfield": {"sc": 2, "st": "riv"}, "shire": {"h": 3, "acc": 1}, "remston": {"h": 1, "st": "riv"}, "southwell": {"h": 2}, "nottingham": {"sc": 4}, "blyth": {"sc": 1, "st": "sub"}},
			"rh": ["mansfield", false], "soldi": [5, 6], "favore": 1, "isp": 3},
		"opzioni": [
			{"t": "Piano Singolo: Muovere Furtivamente Robin Hood a Shire Wood.", "voto": 2,
			 "perche": "Giusto. Il Piano Singolo costa poco e porta Robin Hood, di nuovo Nascosto, fra i 3 Compari Nascosti di Shire Wood: lo Sceriffo non sa più quale pezzo sia. In più il Piano Singolo sta a sinistra sul tracciato dell'Iniziativa: alla prossima carta sarai di nuovo tu a scegliere per primo.",
			 "dopo": {"sp": {"shire": {"h": 3}}, "rh": ["shire", true]}},
			{"t": "Piani e Azioni: tre Rapine e un'Ispirazione.", "voto": 0,
			 "perche": "Un turno ricco, ma lascia Robin Hood dov'è: allo Sceriffo, che sceglie dopo di te, basta un Piano Singolo di Cattura a Mansfield. Robin Hood in Prigione vale +1 Ordine e ti toglie il capo fino all'Ispezione. Nessuna Rapina vale tanto.",
			 "dopo": {"rh": ["prigione", false], "favore": -1}},
			{"t": "Passare per incassare Scellini.", "voto": 0,
			 "perche": "Passare dà Scellini ma non sposta Robin Hood, e lo Sceriffo potrà Catturarlo con tutta calma. Passare è una buona mossa solo quando non hai pezzi in pericolo.",
			 "dopo": {"rh": ["prigione", false], "soldi": [6, 6], "favore": -1}},
		],
		"lezione": "Chi sceglie per primo decide che cosa resta all'altro. Quando un tuo pezzo importante è in pericolo, usa l'Iniziativa per metterlo al sicuro prima che l'avversario agisca, e preferisci il Piano Singolo che ti lascia Primo.",
	},
	{
		"lato": "rh", "titolo": "Dove nascondere Robin Hood",
		"situazione": "Robin Hood (Nascosto) è a Southwell Forest e deve spostarsi prima che arrivino gli Scagnozzi. Le destinazioni possibili sono tre: Mansfield (Sottomesso, 2 Scagnozzi, nessun Compare), Remston (In Rivolta, 1 Scagnozzo, nessun Compare) e Shire Wood (Foresta con Accampamento e 3 Compari Nascosti). Dove lo porti?",
		"stato": {"sp": {"southwell": {"h": 1}, "mansfield": {"sc": 2, "st": "sub"}, "remston": {"sc": 1, "st": "riv"}, "shire": {"h": 3, "acc": 1}, "nottingham": {"sc": 5}},
			"rh": ["southwell", true], "soldi": [4, 8], "favore": -1, "isp": 5},
		"opzioni": [
			{"t": "A Shire Wood, fra i 3 Compari Nascosti.", "voto": 2,
			 "perche": "La scelta migliore. Fra 4 pezzi Nascosti lo Sceriffo non sa quale sia Robin Hood. In Foresta la Pattuglia Rivela un pezzo ogni 2 Scagnozzi, quindi gli servirebbero 8 Scagnozzi per scoprire tutti. E l'Accampamento permette di Reclutare e Nascondere lì stesso.",
			 "dopo": {"sp": {"shire": {"h": 3}}, "rh": ["shire", true]}},
			{"t": "A Remston, Comune In Rivolta.", "voto": 1,
			 "perche": "Non male: in un Comune In Rivolta servono 2 Scagnozzi per Catturare un pezzo, e a Remston ce n'è uno solo. Ma Robin Hood sarebbe l'unico pezzo Nascosto lì: lo Sceriffo capisce subito chi è, e una Pattuglia da Mansfield porterebbe gli Scagnozzi che mancano.",
			 "dopo": {"rh": ["remston", true]}},
			{"t": "A Mansfield, per Donare.", "voto": 0,
			 "perche": "Errore. Robin Hood sarebbe da solo con 2 Scagnozzi in un Comune Sottomesso: basta uno Scagnozzo per Rivelare un pezzo e uno per Catturarlo. E con più Scagnozzi che Compari non potresti nemmeno Donare.",
			 "dopo": {"rh": ["mansfield", true]}},
		],
		"lezione": "Robin Hood è al sicuro quando è confuso fra molti Compari Nascosti, in Foresta (Pattuglia dimezzata) o nei Comuni In Rivolta (Cattura dimezzata). Da solo vicino agli Scagnozzi è un regalo allo Sceriffo.",
	},
	{
		"lato": "sh", "titolo": "Mai lasciare impuniti i Rivelati",
		"situazione": "Robin Hood ha appena Rapinato a Southwell Forest: lì ci sono 2 Compari Rivelati e i tuoi 2 Scagnozzi. A Shire Wood ci sono 3 pezzi Nascosti e un Accampamento. Hai 4 Scellini e sei Primo. Che cosa fai?",
		"stato": {"sp": {"southwell": {"r": 2, "sc": 2}, "shire": {"h": 3, "acc": 1}, "nottingham": {"sc": 4}, "blyth": {"sc": 1, "st": "sub"}, "mansfield": {"sc": 1, "st": "sub"}},
			"rh": ["shire", true], "soldi": [7, 4], "favore": 1, "isp": 4, "primo": "sh"},
		"opzioni": [
			{"t": "Catturare a Southwell Forest.", "voto": 2,
			 "perche": "Esatto. Catturare è gratis e in Foresta ogni Scagnozzo toglie un pezzo Rivelato: i 2 Compari vanno in Prigione, dove resteranno a lungo (all'Ispezione ne esce solo la metà). Se aspetti, Robin Hood li Nasconde o li sposta con Muovere Furtivamente.",
			 "dopo": {"sp": {"southwell": {"r": 0}}, "prigione": 2}},
			{"t": "Pattugliare Shire Wood con 4 Scagnozzi da Nottingham.", "voto": 0,
			 "perche": "In Foresta la Pattuglia Rivela un pezzo ogni 2 Scagnozzi: con 4 ne scopri 2 su 3, senza Catturare nulla in questo turno. Intanto i 2 Compari già Rivelati a Southwell scappano.",
			 "dopo": {"sp": {"nottingham": {"sc": 0}, "shire": {"sc": 4, "h": 1, "r": 2}}, "soldi": [7, 2]}},
			{"t": "Reclutare 4 Scagnozzi a Nottingham.", "voto": 0,
			 "perche": "Rinforzare Nottingham è utile per le Cavalcate e il Tesoro, ma spreca un'occasione unica: Compari Rivelati accanto ai tuoi Scagnozzi da prendere gratis.",
			 "dopo": {"sp": {"nottingham": {"sc": 8}}, "soldi": [7, 2]}},
		],
		"lezione": "Ogni Rapina lascia i Compari Rivelati: è la finestra in cui lo Sceriffo li può Catturare gratis. Tieni Scagnozzi vicino ai bersagli di Robin Hood e cerca di essere Primo dopo le sue Rapine.",
	},
	{
		"lato": "sh", "titolo": "Il Tributo e la scorta",
		"situazione": "Un Tributo (vale 2 passi di Ordine se arriva a Nottingham) deve passare da Tuxford a Southwell Forest, dove si nascondono 2 Compari. In Southwell non ci sono Scagnozzi; a Nottingham ne hai 5. Come lo proteggi?",
		"stato": {"sp": {"tuxford": {"sc": 1, "st": "sub", "carri": [{"t": "tri", "riv": false}]}, "southwell": {"h": 2}, "nottingham": {"sc": 5}, "shire": {"h": 1, "acc": 1}},
			"rh": ["shire", true], "soldi": [4, 7], "favore": -1, "isp": 4, "primo": "sh"},
		"opzioni": [
			{"t": "Tenere fermo il Tributo e Pattugliare Southwell con 4 Scagnozzi; partirà alla carta successiva.", "voto": 2,
			 "perche": "Ottimo. In Foresta 4 Scagnozzi Rivelano entrambi i Compari, e per Rapinare servono pezzi Nascosti da Rivelare: il Tributo è al sicuro. Inoltre i Compari Rivelati accanto a 4 Scagnozzi potranno essere Catturati alla prossima occasione.",
			 "dopo": {"sp": {"nottingham": {"sc": 1}, "southwell": {"sc": 4, "h": 0, "r": 2}}}},
			{"t": "Muovere il Tributo con uno Scagnozzo di scorta.", "voto": 1,
			 "perche": "Meglio di niente: con la scorta la Rapina (2 Compari più dado verde contro 1 Scagnozzo) riesce solo con 0 o più, 4 facce su 6. Il Tributo resta comunque esposto due volte su tre.",
			 "dopo": {"sp": {"southwell": {"sc": 1, "carri": [{"t": "tri", "riv": false}]}, "tuxford": {"sc": 0, "carri": []}}}},
			{"t": "Muovere il Tributo senza scorta: è più veloce.", "voto": 0,
			 "perche": "Errore grave: 2 Compari contro nessuno Scagnozzo vincono con qualunque dado. Un Tributo Rapinato non ti porta i suoi 2 passi di Ordine e dà a Robin Hood Scellini e un passo di Giustizia.",
			 "dopo": {"sp": {"southwell": {"carri": [{"t": "tri", "riv": false}]}, "tuxford": {"carri": []}}}},
		],
		"lezione": "I Carri sono la tua cassa e il tuo Ordine. Prima di farli passare accanto alla banda, Rivela i Compari con una Pattuglia: senza pezzi Nascosti Robin Hood non può Rapinare. La scorta aiuta, ma non basta contro molti Compari.",
	},
	{
		"lato": "sh", "titolo": "I cinque Comuni",
		"situazione": "La prossima carta è l'Ispezione. Sono Sottomessi Blyth, Newark, Tuxford e Bingham (4). Mansfield è In Rivolta ma ci sono 2 tuoi Scagnozzi e nessun Compare; Retford è In Rivolta con un Compare e uno Scagnozzo. Hai 3 Scellini per un solo spazio. Dove agisci?",
		"stato": {"sp": {"blyth": {"sc": 1, "st": "sub"}, "newark": {"sc": 1, "st": "sub"}, "tuxford": {"sc": 1, "st": "sub"}, "bingham": {"sc": 1, "st": "sub"}, "mansfield": {"sc": 2, "st": "riv"}, "retford": {"h": 1, "sc": 1, "st": "riv"}, "remston": {"h": 1, "st": "riv"}, "shire": {"h": 2, "acc": 1}, "nottingham": {"sc": 3}},
			"rh": ["shire", true], "soldi": [5, 3], "favore": -1, "isp": 1, "primo": "sh"},
		"opzioni": [
			{"t": "Reclutare a Mansfield: torna Sottomesso.", "voto": 2,
			 "perche": "Giusto. Con 5 Comuni Sottomessi l'Ispezione sposta il Favore verso l'Ordine invece che verso la Giustizia: due passi di differenza con una sola mossa. Mansfield è sicuro perché i tuoi 2 Scagnozzi sono più dei Compari (nessuno): Robin Hood non può Donare per riportarlo In Rivolta.",
			 "dopo": {"sp": {"mansfield": {"st": "sub"}}, "soldi": [5, 1], "favore": -2}},
			{"t": "Reclutare a Retford: torna Sottomesso.", "voto": 0,
			 "perche": "Arrivi a 5, ma a Retford c'è un Compare contro un solo Scagnozzo: Compari almeno quanti gli Scagnozzi, quindi Robin Hood può Donare (anche nella fase di Furbizia dell'Ispezione) e riportarlo In Rivolta. Scegli sempre i Comuni dove hai la maggioranza.",
			 "dopo": {"sp": {"retford": {"st": "sub"}}, "soldi": [5, 1], "favore": 1}},
			{"t": "Pattugliare Shire Wood per cercare Robin Hood.", "voto": 0,
			 "perche": "Con l'Ispezione in arrivo la caccia può aspettare: restano 4 Comuni Sottomessi e il Favore va di un passo verso la Giustizia.",
			 "dopo": {"favore": 1}},
		],
		"lezione": "Lo Sceriffo vince all'Ispezione con 5 Comuni Sottomessi. Nel turno prima dell'Ispezione rimetti in riga i Comuni dove hai più Scagnozzi che Compari: lì Robin Hood non può Donare.",
	},
	{
		"lato": "sh", "titolo": "Quando non Confiscare",
		"situazione": "L'Ispezione è la prossima carta e hai esattamente 5 Comuni Sottomessi. Hai solo 1 Scellino. Potresti Confiscare (gratis, due Carri sulla Strada ma i Comuni scelti passano In Rivolta), Disperdere a Mansfield o Passare. Che cosa fai?",
		"stato": {"sp": {"blyth": {"sc": 1, "st": "sub"}, "newark": {"sc": 1, "st": "sub"}, "tuxford": {"sc": 1, "st": "sub"}, "bingham": {"sc": 1, "st": "sub"}, "mansfield": {"sc": 2, "st": "sub", "h": 1}, "retford": {"h": 1, "st": "riv"}, "remston": {"h": 1, "st": "riv"}, "shire": {"h": 2, "acc": 1}, "nottingham": {"sc": 3}},
			"rh": ["shire", true], "soldi": [3, 1], "favore": -2, "isp": 1, "primo": "sh"},
		"opzioni": [
			{"t": "Passare: incasso Scellini e conservo i 5 Comuni.", "voto": 2,
			 "perche": "Esatto. Ogni altra mossa toglie Comuni Sottomessi proprio prima del conteggio. Passando guadagni Scellini per la prossima Ballata e l'Ispezione porta il Favore a 3 di Ordine.",
			 "dopo": {"soldi": [3, 3], "favore": -3}},
			{"t": "Confiscare a Blyth e Tuxford: due Carri e soldi futuri.", "voto": 0,
			 "perche": "I Carri sono preziosi, ma la Confisca rende Blyth e Tuxford In Rivolta: scendi a 3 Comuni Sottomessi e l'Ispezione sposta il Favore verso la Giustizia invece che verso l'Ordine. La Confisca si fa a inizio Ballata, quando c'è tempo per rimettere in riga i Comuni.",
			 "dopo": {"sp": {"blyth": {"st": "riv", "carri": [{"t": "tal", "riv": false}]}, "tuxford": {"st": "riv", "carri": [{"t": "tal", "riv": false}]}}, "favore": -1}},
			{"t": "Disperdere a Mansfield per eliminare il Compare.", "voto": 0,
			 "perche": "Disperdere costa 3 Scellini (non li hai) e rende il Comune In Rivolta: perderesti proprio uno dei 5 Comuni. Si Disperde dove la Rivolta c'è già.",
			 "dopo": {"sp": {"mansfield": {"h": 0, "st": "riv"}}, "favore": -1}},
		],
		"lezione": "Confisca e Dispersione accendono la Rivolta: usale quando l'Ispezione è lontana. Vicino all'Ispezione proteggi i 5 Comuni, anche a costo di Passare.",
	},
]

# =============================================================================

static func apri(m) -> void:
	var sc := Scuola.new()
	m.scuola = sc
	m.tutorial = null
	m.modo = "locale"
	m.umani = {"rh": "scuola", "sh": "scuola"}
	sc.vai(m, 0)

func vai(m, i: int) -> void:
	lezione = clampi(i, 0, LEZIONI.size() - 1)
	scelta = -1
	m.g = situazione(LEZIONI[lezione]["stato"])
	m._inizia()

## Costruisce una partita con il tabellone della lezione (senza decisioni in attesa).
static func situazione(st: Dictionary) -> Gioco:
	var g := Gioco.new()
	g.nuova(4242)
	var s := g.s
	for id in Mappa.SPAZI + [Mappa.OLLERTON]:
		s["sp"][id] = {"h": 0, "r": 0, "sc": 0, "acc": 0, "carri": [], "st": ""}
	for c in ["blyth", "mansfield", "bingham", "retford", "tuxford", "newark"]:
		s["sp"][c]["st"] = "sub"
	s["sp"]["remston"]["st"] = "riv"
	applica(g, st)
	s["fase"] = "scuola"
	s["attesa"] = {}
	s["coda"] = []
	s["carta"] = 0
	s["log"] = [{"c": "", "t": "Scuola di strategia."}]
	var mazzo := []
	var n := int(st.get("isp", 4))
	var reg := [1, 2, 4, 6, 7, 8, 10, 12]
	for k in n - 1:
		mazzo.append(reg[k % reg.size()])
	mazzo.append(30)
	s["mazzo"] = mazzo
	return g

static func applica(g: Gioco, st: Dictionary) -> void:
	var s := g.s
	for id in st.get("sp", {}):
		for k in st["sp"][id]:
			s["sp"][id][k] = st["sp"][id][k] if not st["sp"][id][k] is Array else st["sp"][id][k].duplicate(true)
	if st.has("rh"):
		s["rh"] = {"dove": st["rh"][0], "nasc": st["rh"][1]}
	if st.has("soldi"):
		s["soldi"] = {"rh": int(st["soldi"][0]), "sh": int(st["soldi"][1])}
	if st.has("favore"):
		s["favore"] = int(st["favore"])
	if st.has("primo"):
		s["primo"] = st["primo"]
	if st.has("prigione"):
		s["prigione"] = int(st["prigione"])

# =============================================================================
# Interfaccia
# =============================================================================

func pannello(m) -> void:
	var L: Dictionary = LEZIONI[lezione]
	m._testa(L["lato"], "Scuola di strategia · %d di %d" % [lezione + 1, LEZIONI.size()])
	m._aggiungi(Tema.etichetta(L["titolo"], 22, Tema.WAX, "titolo"))
	if scelta < 0:
		m._testo(L["situazione"], 16, Tema.INK)
		m._testo("Scegli la mossa che ritieni migliore:", 15, Tema.INK_DIM)
		for i in L["opzioni"].size():
			var o: Dictionary = L["opzioni"][i]
			var b := W.tasto(o["t"], func(): _scegli(m, i), false, Tema.VERDE if L["lato"] == "rh" else Tema.ARGENTO)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(380, 58)
			m._aggiungi(b)
	else:
		var o: Dictionary = L["opzioni"][scelta]
		var esito: String = ["Errore", "Si può fare di meglio", "La mossa migliore"][int(o["voto"])]
		var col: Color = [Tema.ERR, Tema.ORO, Tema.VERDE_SCURO][int(o["voto"])]
		m._aggiungi(Tema.etichetta(esito, 20, col, "sc"))
		m._testo("Hai scelto: " + o["t"], 15, Tema.INK_DIM)
		m._testo(o["perche"], 16, Tema.INK)
		m._aggiungi(Tema.etichetta("La lezione", 17, Tema.WAX, "sc"))
		m._testo(L["lezione"], 15, Tema.INK)
		var r := W.griglia(2)
		r.add_child(W.tasto("Riprova", func(): vai(m, lezione)))
		if lezione < LEZIONI.size() - 1:
			r.add_child(W.tasto("Lezione successiva", func(): vai(m, lezione + 1), true))
		m._aggiungi(r)
	var r2 := W.griglia(2)
	var elenco := W.tasto("Tutte le lezioni", func(): _elenco(m))
	r2.add_child(elenco)
	r2.add_child(W.tasto("Esci al menu", func(): esci(m)))
	m._aggiungi(r2)

func maestro(m) -> void:
	var L: Dictionary = LEZIONI[lezione]
	if scelta < 0:
		m._maestro_mostra("", [])
		return
	var schede := []
	for i in L["opzioni"].size():
		if i != scelta:
			var a: Dictionary = L["opzioni"][i]
			schede.append(["Opzione %s" % ["A", "B", "C"][i], a["t"] + "\n" + a["perche"]])
	m._maestro_mostra("Il Maestro · le altre mosse", schede)

func _scegli(m, i: int) -> void:
	scelta = i
	m._maestro_scheda = 0
	var o: Dictionary = LEZIONI[lezione]["opzioni"][i]
	applica(m.g, o.get("dopo", {}))
	m._aggiorna_tutto()

func _elenco(m) -> void:
	var box: VBoxContainer = m._finestra("Scuola di strategia")
	box.add_child(Tema.paragrafo("Ogni lezione presenta una situazione reale di gioco: scegli la mossa e il Maestro ti spiega perché è giusta o sbagliata.", 15, Tema.INK, 620))
	var gr := W.griglia(2)
	for i in LEZIONI.size():
		var L: Dictionary = LEZIONI[i]
		gr.add_child(W.tasto("%s · %s" % ["Robin Hood" if L["lato"] == "rh" else "Sceriffo", L["titolo"]], func(): m._chiudi_finestra(); vai(m, i), i == lezione, Tema.VERDE if L["lato"] == "rh" else Tema.ARGENTO))
	box.add_child(gr)
	box.add_child(W.tasto("Chiudi", func(): m._chiudi_finestra()))

func esci(m) -> void:
	m.scuola = null
	m.schermo.visible = false
	m.menu.visible = true
	m._menu_principale()
