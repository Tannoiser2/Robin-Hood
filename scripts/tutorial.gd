class_name Tutorial
extends RefCounted
## Partita guidata: la prima Ballata del Manuale di Apprendimento, mossa per mossa.
## Si gioca entrambi i lati; per ogni decisione il riquadro spiega che cosa fare e perché,
## evidenzia gli spazi e accetta solo la mossa prevista (oppure la fa con «Fallo per me»).
## Dadi e Viaggiatori sono quelli del Manuale. Alla fine si continua liberamente contro l'IA.

var passo := 0
var finito := false

const PASSI := [
	{"chi": "rh", "tipo": "piazzamento", "cmd": {"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"},
	 "titolo": "Benvenuto a Sherwood",
	 "testo": "Tu guidi entrambe le parti per imparare. Robin Hood vuole la GIUSTIZIA, lo Sceriffo l'ORDINE: il cilindro rosso del Favore Reale sul tracciato a sinistra decide chi vince (a 5 durante un'Ispezione Reale si vince subito, altrimenti conta il lato alla fine della terza Ballata).\n\nPrima mossa: Robin Hood dispone la banda, tutta Nascosta. Come nel Manuale: Robin Hood e un Compare a Shire Wood, un Compare a Southwell Forest e uno a Remston. Usa i contatori e premi «Conferma la banda»."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "evento"},
	 "titolo": "Turno 1 · La carta Evento",
	 "testo": "È uscita Little John. In alto a sinistra il numero di Carri da muovere (nessuno ora). Robin Hood è Primo Disponibile e sceglie fra tre caselle del tracciato dell'Iniziativa: Piano Singolo, Evento o Piani e Azioni (oppure passa per 1 Scellino).\n\nLa parte chiara dell'Evento aiuta Robin Hood: scegli «Evento»."},
	{"chi": "rh", "tipo": "evento", "cmd": {"p": {}},
	 "titolo": "Leale compagno",
	 "testo": "Robin Hood si Rivela a Shire Wood, un nuovo Compare Nascosto lo raggiunge e la banda incassa 2 Scellini. Robin Hood Rivelato può essere Catturato: è un rischio calcolato. Premi «Esegui l'Evento»."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "pd"},
	 "titolo": "Tocca allo Sceriffo",
	 "testo": "Il Secondo Disponibile sceglie fra le caselle rimaste. Lo Sceriffo prende «Piani e Azioni»: un Piano in sino a tre spazi e poi un'Azione."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "assolda", "spazi": ["nottingham", "tuxford", "blyth"]},
	 "titolo": "Reclutare Scagnozzi",
	 "testo": "Lo Sceriffo Recluta (2 Scellini a spazio): 4 Scagnozzi a Nottingham e 2 in ciascun Comune Sottomesso scelto. Scegli il Piano «Reclutare» e tocca Nottingham, Tuxford e Blyth, poi Esegui."},
	{"chi": "sh", "tipo": "gesta", "cmd": {"g": "confisca", "conf": [{"sp": "blyth", "t": "tra"}, {"sp": "tuxford", "t": "tal"}]},
	 "titolo": "Confiscare",
	 "testo": "Ora un'Azione. I Carri sono la cassa dello Sceriffo: se arrivano a Nottingham danno Scellini e Ordine. Scegli «Confisca», tocca Blyth e Tuxford e dai un Carro Trappola a Blyth e un Carro Tallage a Tuxford. Il loro tipo resta segreto a Robin Hood, ma i due Comuni si ribellano: passano In Rivolta."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "tuxford", "i": 0, "scorta": true}]},
	 "titolo": "Turno 2 · I Carri si muovono",
	 "testo": "Frate Tuck ha un Carro nell'angolo: lo Sceriffo muove un Carro di uno spazio lungo la Strada verso Nottingham, e può portarsi uno Scagnozzo di scorta. Sposta il Carro di Tuxford verso Southwell Forest, con la scorta."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "pd"},
	 "titolo": "Rafforzare la banda",
	 "testo": "Robin Hood (Primo Disponibile, perché la casella Evento sta a sinistra di Piani e Azioni) non ama questo Evento. Sceglie «Piani e Azioni»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "recluta", "spazi": ["shire", "blyth", "tuxford"], "det": {"shire": "mm", "blyth": "mm", "tuxford": "mm"}},
	 "titolo": "Reclutare",
	 "testo": "Robin Hood Recluta (1 Scellino a spazio) dove non c'è Sottomissione: Foreste e Comuni In Rivolta. Con l'Accampamento di Shire Wood arrivano 2 Compari; a Blyth e Tuxford, appena ribellati, uno ciascuno. Scegli «Reclutare», tocca Shire Wood, Blyth e Tuxford lasciando «Compari», poi Esegui."},
	{"chi": "rh", "tipo": "gesta", "cmd": {"g": "voltagabbana", "sp": "blyth"},
	 "titolo": "Voltagabbana",
	 "testo": "Un'Azione: in un Comune In Rivolta con un Compare, per 1 Scellino uno Scagnozzo scontento passa con Robin Hood. Scegli «Voltagabbana» e tocca Blyth."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "titolo": "Un solo spazio",
	 "testo": "Allo Sceriffo restano Evento e Piano Singolo. Il Piano Singolo occupa la casella più a sinistra: alla prossima carta lo Sceriffo sarà Primo Disponibile. Scegli «Piano Singolo»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "pattuglia", "spazi": ["remston"], "det": {"mosse": [{"da": "mansfield", "a": "remston", "n": 1}, {"da": "bingham", "a": "remston", "n": 1}]}},
	 "titolo": "Pattugliare",
	 "testo": "Pattugliare (2 Scellini) porta Scagnozzi da spazi adiacenti e Rivela un Compare per Scagnozzo (uno ogni due nelle Foreste). Scegli «Pattugliare», tocca Remston e porta 1 Scagnozzo da Mansfield e 1 da Bingham. Nottingham non è adiacente a Remston: c'è il fiume senza ponte."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "southwell", "i": 0, "scorta": false}, {"sp": "blyth", "i": 0, "scorta": true}]},
	 "titolo": "Turno 3 · Due Carri",
	 "testo": "Bandito Sociale chiede due Carri. Quello di Southwell entra a Nottingham (era un Tallage: +5 Scellini, +1 Ordine); quello di Blyth va a Tuxford con la scorta. Seleziona i due Carri e lascia la scorta solo a quello di Blyth."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "pd"},
	 "titolo": "Lo Sceriffo colpisce",
	 "testo": "Ora lo Sceriffo è Primo Disponibile. Sceglie «Piani e Azioni»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "cattura", "spazi": ["remston"]},
	 "titolo": "Catturare",
	 "testo": "Catturare è gratis: ogni Scagnozzo toglie un pezzo Rivelato (in un Comune In Rivolta ne servono due). A Remston ci sono 2 Scagnozzi e il Compare Rivelato: va in Prigione. Scegli «Catturare» e tocca Remston."},
	{"chi": "sh", "tipo": "gesta", "cmd": {"g": "disperdere", "sp": "blyth"},
	 "titolo": "Disperdere",
	 "testo": "Disperdere (3 Scellini) scaccia sino a due pezzi da un Comune con Scagnozzi, anche Nascosti, e lo lascia In Rivolta. Blyth è già In Rivolta: nessun danno per lo Sceriffo. Scegli «Disperdere» e tocca Blyth."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "titolo": "Riprendere terreno",
	 "testo": "Robin Hood perde presenza. Sceglie un «Piano Singolo»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "furtivo", "det": {"mosse": [{"da": "shire", "a": "southwell", "n": 1}, {"da": "shire", "a": "blyth", "n": 2}, {"da": "shire", "a": "mansfield", "n": 0, "rh": true}]}},
	 "titolo": "Muovere Furtivamente",
	 "testo": "Si sceglie lo spazio di PARTENZA (Shire Wood) e poi da lì si muove dove si vuole negli spazi adiacenti: 1 Compare a Southwell Forest, 2 a Blyth e Robin Hood da solo a Mansfield. Chi si muove torna Nascosto (a meno di entrare in uno spazio Sottomesso con più di 3 pezzi in tutto): lo Sceriffo non saprà più dov'è Robin Hood. Un Compare resta a guardia dell'Accampamento."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "tuxford", "i": 0, "scorta": true}]},
	 "titolo": "Turno 4 · Esca o bluff?",
	 "testo": "Carri Veloci: un Carro. Lo Sceriffo porta il Carro di Tuxford a Southwell Forest, con la scorta: è un Carro Trappola, ma Robin Hood non lo sa."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "pd"},
	 "titolo": "Tempo di rapine",
	 "testo": "Robin Hood è Primo Disponibile e abbocca: «Piani e Azioni»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "rapina", "spazi": ["southwell", "blyth", "mansfield"], "det": {"southwell": {"b": "carro", "ci": 0, "rivela": 2, "rh": false}, "blyth": {"b": "viaggiatore", "ci": 0, "rivela": 2, "rh": false}, "mansfield": {"b": "viaggiatore", "ci": 0, "rivela": 0, "rh": true}}},
	 "titolo": "Rapinare",
	 "testo": "La Rapina è gratis, in sino a tre spazi con Compari Nascosti. Per ognuno si sceglie il bersaglio (Viaggiatore, Carro, o il Tesoro a Nottingham) e quanti Compari Rivelare: riesce se pezzi + dado superano Scagnozzi + Difesa. Dado verde nelle Foreste e nei Comuni In Rivolta, bianco altrove.\n\nTocca Southwell (il Carro, Rivela 2), Blyth (Viaggiatore, Rivela 2) e Mansfield (Viaggiatore con Robin Hood)."},
	{"chi": "rh", "tipo": "viaggiatore", "cmd": {"opz": "s"},
	 "titolo": "I Monaci",
	 "testo": "A Southwell era una Trappola: +2 di Difesa e 2 Scagnozzi, il dado ha dato +2 e non basta. I rapinatori finiscono in Prigione.\n\nA Blyth passano i Monaci (Difesa 0). Ogni Viaggiatore ha due opzioni: sopra la più sicura, sotto la più ricca ma pericolosa. Scegli «Punizione brutale!»."},
	{"chi": "rh", "tipo": "viaggiatore", "cmd": {"opz": "s"},
	 "titolo": "Richard at the Lea",
	 "testo": "Successo: 3 Scellini e i Monaci finiscono tra le Vittime. A Mansfield arriva Richard at the Lea: invece di tirare il dado bianco, Robin Hood gli presta 3 Scellini. Retford si ribella, nasce un Accampamento (+1 Giustizia) e la carta esce dal gioco. Scegli «Prestito di denaro»."},
	{"chi": "rh", "tipo": "gesta", "cmd": {"g": "donare", "spazi": ["mansfield"]},
	 "titolo": "Donare",
	 "testo": "Con un'Azione Robin Hood Dona: 2 Scellini per Comune Sottomesso con almeno tanti Compari quanti Scagnozzi, che passa In Rivolta. Scegli «Donare», tocca Mansfield e conferma."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "passa", "box": "evento"},
	 "titolo": "Passare",
	 "testo": "Lo Sceriffo è a corto di Scellini e passa: mettendo il cilindro sulla casella Evento prende 2 Scellini e sarà comunque Primo Disponibile. Premi «Evento +2 Scell.» sotto «Oppure passa»."},
	{"chi": "sh", "tipo": "ev_scelta", "cmd": {"p": {"si": false}},
	 "titolo": "Turno 5 · Evento Fortuna",
	 "testo": "Regina Eleonora ha la ruota della fortuna: nessuno sceglie azioni, si esegue il testo e basta, senza cambiare chi è Primo. Lo Sceriffo potrebbe mandare un Cavaliere tra le Vittime, ma rinuncia: con meno di 4 Vittime il Favore va verso la Giustizia. Scegli «No» e conferma."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "southwell", "i": 0, "scorta": false}]},
	 "titolo": "Turno 6 · La Trappola arriva",
	 "testo": "Imboscata: un Carro. La Trappola entra a Nottingham: +2 Scellini e +1 Ordine. I Carri arrivati vanno nella casella dei Carri Usati fino alla prossima Ispezione."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "pd"},
	 "titolo": "Caccia a Robin Hood",
	 "testo": "Lo Sceriffo sceglie «Piani e Azioni»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "pattuglia", "spazi": ["mansfield", "shire", "tuxford"], "det": {"mosse": [{"da": "nottingham", "a": "mansfield", "n": 1}, {"da": "remston", "a": "mansfield", "n": 1}, {"da": "southwell", "a": "shire", "n": 2}]}},
	 "titolo": "Pattuglia su tre spazi",
	 "testo": "Pattuglia a Mansfield (1 Scagnozzo da Nottingham e 1 da Remston), a Shire Wood (2 da Southwell Forest: nella Foresta ne servono due per Rivelare un Compare) e a Tuxford senza muovere nessuno, solo per Rivelare. Costa 6 Scellini."},
	{"chi": "sh", "tipo": "gesta", "cmd": {"g": "cavalcata", "sp": "retford", "n": 2},
	 "titolo": "Cavalcata",
	 "testo": "Cavalcata: sino a 4 Scagnozzi da Nottingham verso un Comune qualsiasi, anche lontano. Scegli «Cavalcata», regola 2 Scagnozzi e tocca Retford."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "titolo": "Fuga",
	 "testo": "Robin Hood, Rivelato a Mansfield fra due Scagnozzi, rischia la Cattura. «Piano Singolo»!"},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "furtivo", "det": {"mosse": [{"da": "mansfield", "a": "remston", "n": 0, "rh": true}]}},
	 "titolo": "Sparire nella folla",
	 "testo": "Muovi Furtivamente Robin Hood da Mansfield a Remston: torna Nascosto. Partenza Mansfield, arrivo Remston, «Con Robin Hood»."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "pd"},
	 "titolo": "Turno 7 · Accampamenti",
	 "testo": "La Grande Fuga sarebbe allettante, ma gli Accampamenti sono minacciati. «Piani e Azioni»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "recluta", "spazi": ["blyth", "shire", "retford"], "det": {"blyth": "campo", "shire": "mm", "retford": "mm"}},
	 "titolo": "Un Accampamento a Blyth",
	 "testo": "Recluta a Blyth scegliendo «Accampamento» (un Compare diventa un Accampamento: +1 Giustizia), e a Shire Wood e Retford, dove gli Accampamenti danno 2 Compari ciascuno."},
	{"chi": "rh", "tipo": "gesta", "cmd": {"g": "ispirare", "sp": "remston"},
	 "titolo": "Ispirare",
	 "testo": "Robin Hood Nascosto in un Comune si Rivela e Ispira: se è Sottomesso passa In Rivolta, se è già In Rivolta il Favore va di un passo verso la Giustizia. Scegli «Ispirare» e tocca Remston."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "titolo": "Ristabilire l'ordine",
	 "testo": "A Remston c'è un solo Scagnozzo: non basta per Catturare in un Comune In Rivolta. Lo Sceriffo sceglie «Piano Singolo»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "assolda", "spazi": ["mansfield"]},
	 "titolo": "Rimettere in riga Mansfield",
	 "testo": "Reclutare in un Comune In Rivolta dove gli Scagnozzi superano i Compari lo rende Sottomesso (senza nuovi Scagnozzi). Scegli «Reclutare» e tocca Mansfield."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "rapina", "spazi": ["shire"], "det": {"shire": {"b": "viaggiatore", "ci": 0, "rivela": 2, "rh": false}}},
	 "titolo": "Ispezione Reale",
	 "testo": "Fine della Ballata. Fase dei Disordini: 3 Comuni Sottomessi, +1 Giustizia (con 5 o più sarebbe andato verso l'Ordine). Nessuno è a 5: si continua.\n\nFase della Furbizia: Robin Hood incassa 1 Scellino per Accampamento in Foresta e può Rapinare in uno spazio. Rapina a Shire Wood un Viaggiatore, Rivelando i 2 Compari Nascosti."},
	{"chi": "rh", "tipo": "viaggiatore", "cmd": {"opz": "u"},
	 "titolo": "Prudenza",
	 "testo": "Un Nobile Cavaliere (Difesa 2) con 2 Scagnozzi: serve un +3. Meglio l'opzione sicura, «Passo d'arme»: se fallisce non succede niente."},
	{"chi": "sh", "tipo": "rischiera_sh", "cmd": {"mosse": [{"da": "blyth", "a": "newark", "n": 1}, {"da": "retford", "a": "newark", "n": 1}, {"da": "tuxford", "a": "newark", "n": 1}, {"da": "shire", "a": "bingham", "n": 2}, {"da": "remston", "a": "mansfield", "n": 1}]},
	 "titolo": "Governo e Rischieramento",
	 "testo": "Metà dei prigionieri è tornata libera; lo Sceriffo ha riscosso 1 Scellino per spazio Sottomesso e i Comuni In Rivolta hanno perso metà degli Scagnozzi. Ora gli Scagnozzi in Comuni In Rivolta e Foreste devono andare in spazi Sottomessi. Premi «Decido io» per farlo a mano, oppure «Fallo per me»: 3 a Newark, 2 a Bingham, 1 a Mansfield."},
	{"chi": "rh", "tipo": "rischiera_rh", "cmd": {"mosse": [{"da": "tuxford", "a": "blyth", "n": 1, "rh": false}, {"da": "remston", "a": "shire", "n": 0, "rh": true}]},
	 "titolo": "La banda si nasconde",
	 "testo": "Tutta la banda torna Nascosta; chi è in spazi Sottomessi va in Foresta o in un Comune con Accampamento. Il Compare di Tuxford va a Blyth e Robin Hood torna a Shire Wood. Alla fine si può scambiare in segreto Robin Hood con un altro Compare."},
]

func prepara() -> Gioco:
	var g := Gioco.new()
	g.nuova(4242)
	var s := g.s
	s["soldi"] = {"rh": 10, "sh": 11}
	var primi := [5, 23, 9, 22, 3, 13, 11, 30]
	var resto := []
	for i in range(1, 30):
		if not i in primi and not i in Gioco.FORTUNE:
			resto.append(i)
	var fort := []
	for f in Gioco.FORTUNE:
		if f != 3:
			fort.append(f)
	resto = g._mescola(resto)
	fort = g._mescola(fort)
	var mazzo := primi.duplicate()
	for b in 2:
		var q := []
		for k in 4:
			q.append(resto.pop_back())
		q.append(fort.pop_back())
		q = g._mescola(q)
		mazzo += [resto.pop_back(), resto.pop_back()] + q + [31 if b == 0 else 32]
	s["mazzo"] = mazzo
	var tv := [6, 5, 3]
	var altri := []
	for i in range(1, 11):
		if not i in tv:
			altri.append(i)
	s["viagg"]["mazzo"] = tv + g._mescola(altri)
	s["dadi"] = [2, 1, 0]
	s["log"].append({"c": "", "t": "Tutorial: la prima Ballata del Manuale di Apprendimento."})
	passo = 0
	return g

## Il passo atteso ora (o {}).
func atteso(m) -> Dictionary:
	if finito or passo >= PASSI.size():
		return {}
	var at: Dictionary = m.g.s["attesa"]
	var p: Dictionary = PASSI[passo]
	if at.is_empty() or at["chi"] != p["chi"] or at["tipo"] != p["tipo"]:
		return {}
	return p

func aggiorna(m) -> void:
	if finito:
		return
	# avanza oltre i passi già fatti
	while passo < PASSI.size():
		var at: Dictionary = m.g.s["attesa"]
		var p: Dictionary = PASSI[passo]
		if not at.is_empty() and at["chi"] == p["chi"] and at["tipo"] == p["tipo"]:
			break
		if int(m.g.s.get("tut_fatti", 0)) > passo:
			passo += 1
			continue
		break
	if passo >= PASSI.size() or m.g.s["ballata"] >= 2:
		finito = true
		m.umani = {"rh": "locale", "sh": "ia"}
		m._avviso("Tutorial completato! Continua la partita: ora lo Sceriffo è l'IA.", Tema.ORO_HI)
		m.tutorial = null

func ammesso(m, chi: String, cmd: Dictionary) -> bool:
	var p := atteso(m)
	if p.is_empty():
		return true
	if _uguali(p["cmd"], cmd, p["tipo"]):
		m.g.s["tut_fatti"] = passo + 1
		passo += 1
		return true
	m._avviso("Nel tutorial segui la mossa indicata (oppure premi «Fallo per me»).", Tema.ERR)
	return false

func _uguali(a, b, tipo: String) -> bool:
	if tipo == "rischiera_sh" or tipo == "rischiera_rh":
		return true
	return _norm(a) == _norm(b)

## Forma canonica di un comando: chiavi ordinate, valori vuoti o falsi tolti, numeri interi.
func _norm(x) -> String:
	if x is Dictionary:
		var k: Array = x.keys()
		k.sort()
		var r := []
		for kk in k:
			var v = x[kk]
			if v == null or (v is bool and v == false) or (v is String and v == "") or (v is Array and v.is_empty()):
				continue
			if kk == "ci" and int(v) == 0:
				continue
			if (kk == "n" or kk == "rivela") and int(v) == 0:
				continue
			r.append(str(kk) + "=" + _norm(v))
		return "{" + ",".join(r) + "}"
	if x is Array:
		var r := []
		for v in x:
			r.append(_norm(v))
		r.sort()
		return "[" + ",".join(r) + "]"
	if x is float:
		return str(int(x))
	return str(x)

func pannello(m) -> void:
	var p := atteso(m)
	if p.is_empty():
		return
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Tema.box(Color("f7edd2"), Tema.ORO, 2, 8, 10))
	var v := VBoxContainer.new()
	box.add_child(v)
	v.add_child(Tema.etichetta("Tutorial %d/%d · %s" % [passo + 1, PASSI.size(), p["titolo"]], 17, Tema.WAX, "sc"))
	v.add_child(Tema.paragrafo(p["testo"], 15, Tema.INK, 380))
	v.add_child(W.tasto("Fallo per me", func():
		var cmd: Dictionary = p["cmd"].duplicate(true)
		m.g.s["tut_fatti"] = passo + 1
		passo += 1
		var at: Dictionary = m.g.s["attesa"]
		var err: String = m.g.esegui(at["chi"], cmd)
		if err != "":
			m._avviso("Tutorial: " + err, Tema.ERR)
		m.sel = {}
		m.picker = {}
		m._dopo_cambio()))
	m.pannello.add_child(box)
