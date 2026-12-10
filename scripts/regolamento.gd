class_name Regolamento
extends RefCounted
## Regolamento completo consultabile in gioco: capitoli a sinistra, pagine a destra (niente
## barre di scorrimento). Testo riscritto dal regolamento italiano, con errata e FAQ ufficiali
## (aprile 2025) e consigli di strategia.

const CAPITOLI := [
	["Lo scopo del gioco", """Due giocatori si sfidano nel Nottinghamshire del XII secolo: uno guida Robin Hood e la sua Allegra Compagnia (verde), l'altro lo Sceriffo di Nottingham con i suoi Scagnozzi (argento).

Tutto ruota attorno al Favore Reale, il cilindro rosso sul tracciato a sinistra del tabellone: va da 7 Giustizia a 7 Ordine e non ha lo zero, quindi una delle due parti è sempre in vantaggio.

• Vittoria immediata: se durante la Fase dei Disordini di un'Ispezione Reale il Favore è a 5 o più verso la Giustizia vince Robin Hood, verso l'Ordine vince lo Sceriffo.
• Fine naturale: quando esce Il Ritorno di Re Riccardo (dopo la terza Ballata) si svolge solo la Fase dei Disordini e vince chi ha il Favore dalla propria parte.

Il Favore va verso la GIUSTIZIA con: Eventi e Viaggiatori; ogni nuovo Accampamento; Ispirare in un Comune già In Rivolta; Rapinare un Carro dei Tributi o il Tesoro; meno di 5 Comuni Sottomessi ai Disordini (3-4: +1, 1-2: +2, nessuno: +3).

Il Favore va verso l'ORDINE con: Eventi e Viaggiatori; ogni Accampamento rimosso; Robin Hood mandato in Prigione; Carri che arrivano a Nottingham (+1, +2 i Tributi); 5 o più Comuni Sottomessi ai Disordini (+1)."""],
	["Il tabellone", """Il tabellone ha tre tipi di spazi.

COMUNI (7: Retford, Blyth, Tuxford, Newark, Mansfield, Bingham, Remston). Ognuno è Sottomesso o In Rivolta (segnalino nella casella quadrata). È facile Rivelare la banda in un Comune, ma più difficile Catturarla se il Comune è In Rivolta. Al massimo un Accampamento per Comune.

FORESTE (Shire Wood e Southwell Forest). Non hanno contadini: mai Sottomesse né In Rivolta. È difficile Rivelare la banda (uno ogni due Scagnozzi) ma facile Catturarla. Al massimo un Accampamento (Will Scarlet ne permette un secondo). Gli Accampamenti in Foresta danno 1 Scellino a Robin Hood a ogni Ispezione.

NOTTINGHAM. Sempre Sottomessa (ma non è un Comune: non conta ai Disordini). Mai Accampamenti. I Carri che vi arrivano si risolvono subito.

COLLINA DI OLLERTON. Inaccessibile, salvo l'Evento La Grande Quercia che vi mette un Accampamento (conta come in Foresta) e, solo per Robin Hood, rende adiacenti Shire Wood con Tuxford e Southwell Forest con Blyth.

ADIACENZE. I confini grigi uniscono gli spazi; i fiumi blu solo dove c'è un ponte (Tuxford-Newark e Mansfield-Remston). Nottingham confina con Mansfield, Shire Wood e Southwell Forest (errata). L'Evento Barche e Ponti può aggiungere un Ponte.

STRADE. I Carri avanzano solo lungo le Strade verso Nottingham: Retford, Blyth e Newark vanno a Tuxford; Tuxford a Southwell; Southwell a Nottingham; Bingham a Remston; Remston a Mansfield; Mansfield a Shire Wood; Shire Wood a Nottingham."""],
	["I pezzi", """ALLEGRI COMPARI (10 cilindri verdi). Nascosti (simbolo in giù) o Rivelati (simbolo in su). Si piazzano sempre Nascosti.

ROBIN HOOD (pezzo speciale). Finché è Nascosto lo Sceriffo non sa quale sia: in questa versione digitale lo vedi solo se giochi Robin Hood (sul TV resta segreto e appare sul tuo telefono). Rivelato, partecipa sempre alle Rapine del suo spazio. Se finisce in Prigione: +1 Ordine.

ACCAMPAMENTI (5 dischi). Sempre visibili. Si rimuovono solo quando nello spazio non resta nessun Compare (neppure Nascosto).

SCAGNOZZI (18 cunei d'argento).

CARRI (6: due Tallage, due Tributi, due Trappola). Coperti finché non vengono Rapinati o arrivano a Nottingham.
• Tallage: +5 Scellini e +1 Ordine all'arrivo; Rapinato dà 5 Scellini a Robin Hood.
• Tributi: +2 Scellini e +2 Ordine all'arrivo; Rapinato dà 2 Scellini e +1 Giustizia.
• Trappola: +2 Scellini e +1 Ordine all'arrivo; Difesa 2; se la Rapina fallisce, tutti i rapinatori sono Catturati.

FORZE DISPONIBILI. I pezzi fuori mappa sono Disponibili. Se manca il pezzo da piazzare, si toglie soltanto quello da sostituire.

PRIGIONE. Vi finiscono i Compari Catturati. Escono all'Ispezione Reale (Robin Hood subito, poi metà degli altri per difetto), con alcuni Eventi o con la Spavalderia di Robin Hood.

SCELLINI. Pubblici. Robin Hood inizia con 5, lo Sceriffo con 9."""],
	["Piazzamento e mazzo", """• Nottingham: 2 Scagnozzi. Blyth, Mansfield, Bingham: 1 Scagnozzo e Sottomessi. Retford, Tuxford, Newark: Sottomessi. Remston: In Rivolta. Shire Wood: un Accampamento.
• Robin Hood mette se stesso e 3 Compari, Nascosti, fra Shire Wood, Southwell Forest e Remston, come preferisce (aperture suggerite: Classica, Bilanciata, Aggressiva).
• Favore Reale su Ordine 1. Robin Hood Primo Disponibile, lo Sceriffo Secondo.

MAZZO EVENTI (lo prepara il gioco). Si tolgono le due Ispezioni Reali (#30-31), il Ritorno di Re Riccardo (#32) e i cinque Eventi Fortuna (#1, 3, 8, 14, 16). Le 24 carte regolari formano tre gruppi: quattro carte mescolate con un Evento Fortuna, sopra altre due carte, sotto un'Ispezione (o Re Riccardo per l'ultimo). Ogni gruppo è una BALLATA: sei Eventi regolari e un Evento Fortuna, poi l'Ispezione.

MAZZO VIAGGIATORI. Si mettono da parte il Vescovo di Hereford (#T11) e Guy di Gisborne (#T12), che entrano solo con gli Eventi omonimi; le altre dieci carte si mescolano. Le carte Derubate vanno negli scarti (rimescolati a ogni Ispezione) o nel mazzo Vittime (che non torna più)."""],
	["Il turno", """A ogni carta Evento:
1. Lo Sceriffo muove i Carri indicati dal numero nell'angolo (0, 1 o 2): ogni Carro di uno spazio lungo la Strada, può portarsi uno Scagnozzo, e deve muoverne quanti più può fino a quel numero.
2. Il Primo Disponibile sceglie una casella del tracciato dell'Iniziativa:
   • PIANO SINGOLO: un Piano in un solo spazio.
   • EVENTO: Robin Hood esegue solo la parte chiara, lo Sceriffo solo quella scura (errata ufficiale).
   • PIANI E AZIONI: un Piano in sino a tre spazi (pagando per ognuno), poi se vuole un'Azione.
   Oppure PASSA mettendo il cilindro in una casella qualsiasi: Robin Hood prende 1 Scellino, lo Sceriffo quanti ne mostra la casella (1, 2 o 3).
3. Il Secondo Disponibile sceglie fra le due caselle rimaste (o passa).
4. Chi ha il cilindro più a sinistra (Piano Singolo, poi Evento, poi Piani e Azioni) diventa Primo Disponibile alla carta seguente.

EVENTI FORTUNA (ruota della fortuna): si muovono i Carri (di solito zero; Giorno di Mercato due), si esegue il testo, nessuno sceglie caselle e l'ordine non cambia.

ISPEZIONE REALE: si muove un Carro e si svolge il Round d'Ispezione. Con Il Ritorno di Re Riccardo solo i Disordini, poi la vittoria.

Ogni spazio può essere scelto una sola volta per lo stesso Piano o la stessa Azione; uno spazio può però subire sia un Piano sia un'Azione. Le azioni gratuite degli Eventi non costano Scellini ma rispettano le altre condizioni."""],
	["Piani di Robin Hood", """RECLUTARE (1 Scellino a spazio; sino a 3 spazi non Sottomessi: Foreste, Comuni In Rivolta o Passivi). In ogni spazio:
• poni 1 Allegro Compare; oppure
• sostituisci un Compare (non Robin Hood) con un Accampamento: +1 Giustizia;
• se c'è già un Accampamento: poni invece 2 Compari, oppure gira Nascosti tutti i Compari lì.

MUOVERE FURTIVAMENTE (1 Scellino per spazio di partenza; sino a 3). Muovi un numero qualsiasi di Compari (anche Robin Hood) dalle partenze a spazi adiacenti; ogni pezzo muove una volta. Se in uno spazio Sottomesso entrano Compari e (Compari entrati + Scagnozzi lì) supera 3, quei Compari sono Rivelati; tutti gli altri che si sono mossi diventano Nascosti. Chi resta fermo non cambia.

RAPINA (gratis; sino a 3 spazi con Compari Nascosti o Robin Hood). In ogni spazio scegli il bersaglio: un Viaggiatore (pesca la prima carta e scegli una delle due opzioni prima di tirare), un Carro (si scopre), o il Tesoro se a Nottingham. Rivela almeno un Compare Nascosto (a meno che non partecipi Robin Hood già Rivelato), poi tira:
• dado BIANCO (-2 -1 -1 0 +1 +2) nei Comuni Sottomessi o Passivi e a Nottingham;
• dado VERDE (-1 -1 0 +1 +2 +3) nei Comuni In Rivolta e nelle Foreste.
Riesce se (Compari Rivelati per questa Rapina + Robin Hood se partecipa + dado) supera (Scagnozzi nello spazio + Difesa del bersaglio). Difesa: sullo scudo del Viaggiatore; Trappola 2; altri Carri e Tesoro 0. Il Tesoro dà 2 Scellini dallo Sceriffo e +1 Giustizia. Se Robin Hood finisce in Prigione: +1 Ordine. La scelta se far partecipare Robin Hood si fa prima di pescare o scoprire."""],
	["Piani dello Sceriffo", """RECLUTARE (2 Scellini a spazio; sino a 3 spazi fra Comuni Sottomessi, Comuni In Rivolta con più Scagnozzi che Compari, e Nottingham):
• Nottingham: 4 Scagnozzi;
• Comune Sottomesso: 2 Scagnozzi;
• Comune In Rivolta (con più Scagnozzi che Compari): torna Sottomesso, senza nuovi Scagnozzi.

PATTUGLIARE (2 Scellini per destinazione; sino a 3). Muovi nella destinazione Scagnozzi dagli spazi adiacenti (ognuno una volta), poi Rivela un Compare per Scagnozzo presente (uno ogni due nelle Foreste). Puoi scegliere una destinazione anche senza muovere nessuno. I pezzi Rivelati sono scelti a caso fra i Nascosti: lo Sceriffo non sa chi sia Robin Hood.

CATTURARE (gratis; sino a 3 spazi con Scagnozzi e pezzi Rivelati o Accampamenti). Togli un pezzo Rivelato per Scagnozzo (uno ogni due nei Comuni In Rivolta): prima i Compari Rivelati (in Prigione), poi Robin Hood se Rivelato (in Prigione, +1 Ordine), poi gli Accampamenti (ai Disponibili, +1 Ordine ciascuno) solo se nello spazio non resta nessun Compare, nemmeno Nascosto."""],
	["Azioni", """Dopo il Piano, con Piani e Azioni, si può fare un'Azione.

ROBIN HOOD
• VOLTAGABBANA (1): in un Comune In Rivolta con un Compare, sostituisci uno Scagnozzo con un Compare.
• DONARE (2 a Comune): sino a 2 Comuni Sottomessi con almeno un Compare e almeno tanti Compari quanti Scagnozzi: diventano In Rivolta.
• SPAVALDERIA (gratis): Robin Hood e sino a un altro Compare dello stesso spazio diventano Nascosti e saltano in spazi adiacenti (anche diversi). Se Robin Hood è in Prigione, evade Rivelato a Nottingham o in uno spazio adiacente.
• ISPIRARE (gratis): Robin Hood Nascosto in un Comune si Rivela; se il Comune è Sottomesso diventa In Rivolta, se è già In Rivolta +1 Giustizia.

SCERIFFO
• CAVALCATA (gratis): sino a 4 Scagnozzi da Nottingham in un Comune qualsiasi.
• CONFISCA (gratis): in sino a 2 Comuni Sottomessi con Scagnozzi poni un Carro (tipo a tua scelta, coperto); quei Comuni diventano In Rivolta.
• DISPERDERE (3): in un Comune con Scagnozzi togli sino a 2 pezzi della banda, anche Nascosti, ai Disponibili (Accampamenti solo quando non restano Compari: +1 Ordine ciascuno). Poi il Comune diventa In Rivolta."""],
	["Viaggiatori", """Ogni Viaggiatore ha una Difesa sullo scudo e due opzioni: quella in alto è sicura, quella in basso rende di più ma punisce il fallimento.

• Ricco Mercante (x2, Difesa 1): 2 Scellini / 4 Scellini e Vittima; se fallisce l'opzione bassa lo Sceriffo prende 2.
• Nobile Cavaliere (x2, Difesa 2): 3 / 5 Scellini e Vittima; se fallisce l'opzione bassa i rapinatori sono Catturati.
• Monaci (x3, Difesa 0): 1 / 3 Scellini e Vittima; se fallisce l'opzione bassa lo spazio diventa Sottomesso.
• Il Vasaio (Difesa 1): 3 Scellini / Robin Hood ricompare Rivelato accanto a Nottingham, 2 Scellini dallo Sceriffo, +1 Giustizia, Vittima; se fallisce l'opzione bassa Robin Hood è Catturato ovunque sia (+1 Ordine, anche se era già in Prigione).
• Il Figlio del Mugnaio (Difesa 0): 2 Scellini / 1 Scellino e un Compare Nascosto, Vittima; se fallisce l'opzione bassa arriva uno Scagnozzo.
• Richard at the Lea (Difesa 1): 2 Scellini / senza tirare paghi 3 Scellini: Retford In Rivolta e Accampamento (+1 Giustizia), la carta esce dal gioco.
• Vescovo di Hereford (Difesa 1, solo con l'Evento): 3 / 6 Scellini e Vittima; se fallisce l'opzione bassa lo Sceriffo prende 3 e lo spazio diventa Sottomesso.
• Guy di Gisborne (Difesa 3, solo con l'Evento): se vince esce dal gioco, se perde i rapinatori sono Catturati.

Il mazzo Vittime conta per Regina Eleonora e Il Corno di Robin."""],
	["Ispezione Reale", """1. DISORDINI. Conta i Comuni Sottomessi (Nottingham e i Passivi non contano): 5-7: +1 Ordine; 3-4: +1 Giustizia; 1-2: +2 Giustizia; 0: +3 Giustizia. Se il Favore è a 5 o più da una parte, la partita finisce. Con Re Riccardo la partita finisce comunque.

2. FURBIZIA. Robin Hood prende 1 Scellino per Accampamento in Foresta (Ollerton compresa); può Rapinare in un solo spazio e poi Donare in sino a due Comuni (pagando). Robin Hood esce di Prigione ai Disponibili, poi metà (per difetto) degli altri prigionieri.

3. GOVERNO. Lo Sceriffo prende 1 Scellino per spazio Sottomesso, Nottingham compresa. Ogni Comune In Rivolta perde metà (per difetto) degli Scagnozzi; poi i Comuni In Rivolta dove gli Scagnozzi superano i Compari tornano Sottomessi.

4. RISCHIERAMENTO. Lo Sceriffo deve portare gli Scagnozzi dei Comuni In Rivolta e delle Foreste in spazi Sottomessi; gli altri possono tornare a Nottingham. I Carri Usati tornano Disponibili. Poi tutta la banda diventa Nascosta; chi è in uno spazio Sottomesso (Nottingham compresa) va in una Foresta o in un Comune con Accampamento, gli altri possono farlo. Robin Hood, se Disponibile, torna in una Foresta; infine può scambiarsi in segreto con un qualsiasi altro Compare sulla mappa.

5. RIPRISTINO. Gli scarti dei Viaggiatori tornano nel mazzo. Robin Hood è Primo Disponibile, lo Sceriffo Secondo. Inizia la nuova Ballata."""],
	["Chiarimenti ufficiali", """Dalle FAQ ufficiali (aprile 2025):
• Eventi: Robin Hood esegue solo la parte chiara, lo Sceriffo solo la scura.
• Robin Hood Nascosto si comporta come un Compare, salvo regole specifiche: non può essere sostituito da un Accampamento con Reclutare.
• Spavalderia funziona anche se Robin Hood è già Nascosto.
• Cattura: prima i Compari Rivelati, poi Robin Hood Rivelato, poi gli Accampamenti solo se non restano Compari Nascosti.
• Rischieramento: la banda può restare o andare negli Accampamenti dei Comuni Sottomessi; anche Nottingham va lasciata.
• «Rivela per...» richiede Robin Hood Nascosto; «Rivela e...» vale in ogni caso.
• Le Armi del Debole: un Comune Passivo resta tale per sempre, anche se un Evento lo «pone» Sottomesso o In Rivolta.
• Racconto di due Amanti può togliere dal gioco perfino Robin Hood: si sposa e vive felice.
• Barche e Ponti: i Carri non usano il nuovo Ponte, seguono solo le Strade.
• Prioressa (parte scura): Robin Hood va ai Disponibili e lo Sceriffo sceglie un altro Compare dello stesso spazio.
• Giorno di Mercato: Robin Hood guadagna metà (per difetto) di quanto ha guadagnato lo Sceriffo.
• Il Vasaio: se l'opzione bassa fallisce, Robin Hood è Catturato anche se già in Prigione (+1 Ordine)."""],
	["Consigli per Robin Hood", """• L'iniziativa è un'arma: chi sceglie per primo limita l'altro. Un Piano Singolo ti rende Primo alla carta dopo.
• Gli Accampamenti valgono doppio: +1 Giustizia subito e rifugio per Reclutare due Compari alla volta. In Foresta danno anche uno Scellino a ogni Ispezione.
• Tieni d'occhio i Disordini: con 4 o meno Comuni Sottomessi il Favore va verso la Giustizia, con 2 o meno di due passi. Donare e Ispirare spostano l'ago.
• Rapina spesso: non costa nulla. Il dado verde (Foreste e Comuni In Rivolta) è molto più generoso. Attento ai Carri scortati: possono essere Trappole.
• Non lasciare Compari Rivelati accanto agli Scagnozzi: Pattuglia più Cattura li manda in Prigione. Reclutare in un Accampamento o Muovere Furtivamente li rinasconde.
• Il segreto di Robin Hood è la tua difesa: usa la Spavalderia e lo scambio segreto al Rischieramento per confondere lo Sceriffo.
• Robin Hood in Prigione costa un Ordine: rivelalo solo quando ne vale la pena (Ispirare, Rapine importanti)."""],
	["Consigli per lo Sceriffo", """• Parti spesso come Secondo: un Piano Singolo ti fa diventare Primo e prepara la combinazione Pattuglia poi Cattura.
• Tieni almeno 1-2 Scagnozzi a Nottingham: il Tesoro ha Difesa 0.
• I Carri sono la tua cassa: Mansfield, Tuxford e Blyth sono vicini a Nottingham. Una scorta li protegge ed è un movimento gratis. I Tributi danno 2 Ordine ma Rapinati danno Giustizia. Le Trappole sono ottime esche dove la banda è numerosa.
• Ricorda che Confisca e Disperdere mandano il Comune In Rivolta: usali dove è già ribelle o dove serve davvero.
• Puntare a 5 Comuni Sottomessi all'Ispezione vale +1 Ordine; scendere a 2 o meno regala due passi a Robin Hood. Reclutare nei Comuni In Rivolta dove hai più Scagnozzi li rimette in riga.
• Gli Accampamenti in Foresta finanziano Robin Hood: Cattura o Disperdi quando la banda li lascia sguarniti.
• Passare sulla casella Piani e Azioni dà 3 Scellini: a volte è la mossa migliore."""],
]

static func apri(radice: Control) -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.65)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	radice.add_child(fondo)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(k, 30)
	fondo.add_child(m)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.box(Tema.PAPER, Tema.ORO, 3, 12, 20))
	m.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	var sx := VBoxContainer.new()
	sx.custom_minimum_size = Vector2(280, 0)
	sx.add_theme_constant_override("separation", 4)
	h.add_child(sx)
	sx.add_child(Tema.etichetta("Regolamento", 30, Tema.VERDE_SCURO, "titolo"))
	var dx := VBoxContainer.new()
	dx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dx)
	var titolo := Tema.etichetta("", 24, Tema.WAX, "sc")
	dx.add_child(titolo)
	var testo := Label.new()
	testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testo.custom_minimum_size = Vector2(500, 0)
	testo.add_theme_font_override("font", Tema.font("libro"))
	testo.add_theme_color_override("font_color", Tema.INK)
	testo.clip_text = true
	dx.add_child(testo)
	var nav := W.riga()
	dx.add_child(nav)
	var st := {"c": 0, "p": 0, "pagine": []}
	var mostra := func():
		var cap: Array = CAPITOLI[st["c"]]
		titolo.text = cap[0]
		var alt: float = maxf(300.0, testo.size.y)
		var fs := clampi(int(alt / 30.0), 15, 19)
		testo.add_theme_font_size_override("font_size", fs)
		var car_riga: float = maxf(40.0, testo.size.x / (fs * 0.48))
		var righe_max: int = maxi(8, int(alt / (fs * 1.32)))
		st["pagine"] = _impagina(cap[1], car_riga, righe_max)
		st["p"] = clampi(st["p"], 0, st["pagine"].size() - 1)
		testo.text = st["pagine"][st["p"]]
		nav.get_child(1).text = "Pagina %d di %d" % [st["p"] + 1, st["pagine"].size()]
	for i in CAPITOLI.size():
		var b := W.tasto(CAPITOLI[i][0], func(): st["c"] = i; st["p"] = 0; mostra.call())
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 15)
		sx.add_child(b)
	nav.add_child(W.tasto("Indietro", func(): st["p"] = maxi(0, st["p"] - 1); mostra.call()))
	var lp := Tema.etichetta("", 15, Tema.INK_DIM)
	lp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(lp)
	nav.add_child(W.tasto("Avanti", func(): st["p"] = mini(st["pagine"].size() - 1, st["p"] + 1); mostra.call()))
	nav.add_child(W.tasto("Chiudi", func(): fondo.queue_free(), true))
	testo.resized.connect(func(): mostra.call())
	mostra.call.call_deferred()

## Divide il testo in pagine che stanno nel riquadro (stima delle righe a capo).
static func _impagina(t: String, car_riga: float, righe_max: int) -> Array:
	var pagine := []
	var cur := ""
	var righe := 0
	for par in t.split("\n"):
		var n := maxi(1, int(ceil(par.length() / car_riga)))
		if righe + n > righe_max and cur != "":
			pagine.append(cur.strip_edges())
			cur = ""
			righe = 0
		cur += par + "\n"
		righe += n
	if cur.strip_edges() != "":
		pagine.append(cur.strip_edges())
	if pagine.is_empty():
		pagine.append("")
	return pagine
