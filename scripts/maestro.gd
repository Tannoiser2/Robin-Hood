class_name Maestro
extends RefCounted
## Il Maestro: consiglia la mossa con le sue ragioni e commenta le mosse del giocatore
## confrontandole con quella che avrebbe scelto lui. Usa l'IA per scegliere e Analisi per spiegare.
## Allo Sceriffo non rivela mai dove sia Robin Hood: lavora su una copia «determinizzata».

const RH := "rh"
const SH := "sh"

## Base su cui ragionare per 'chi' senza barare.
static func base(ia: IA, g: Gioco, chi: String) -> Gioco:
	if chi == SH:
		return ia.determinizza(g)
	return g.copia()

## Porta a termine le decisioni di 'chi' fino a quando tocca all'altro (o finisce la sequenza).
static func completa(ia: IA, c: Gioco, chi: String) -> void:
	var passi := 0
	while not c.finita() and not c.s["attesa"].is_empty() and c.s["attesa"]["chi"] == chi and passi < 8:
		passi += 1
		var cc := ia.candidati(c, chi, 2)
		if cc.is_empty() or c.esegui(chi, cc[0]) != "":
			break

## {cmd, mossa, ragioni[]} per la decisione in attesa di 'chi'.
static func consiglio(ia: IA, g: Gioco, chi: String) -> Dictionary:
	var b := base(ia, g, chi)
	var cmd := ia.decidi(b, chi)
	if cmd.is_empty():
		return {}
	var dopo := b.copia()
	if dopo.esegui(chi, cmd) != "":
		return {}
	completa(ia, dopo, chi)
	var r := Analisi.spiega(b, dopo, chi)
	if r.is_empty():
		r = [_generica(b, chi, cmd)]
	return {"cmd": cmd, "mossa": Analisi.descrivi(b, chi, cmd), "ragioni": r}

## Commento a una mossa già scelta dal giocatore (prima che venga eseguita).
## Ritorna {voto: "ottima"/"buona"/"debole", testo[]}.
static func commenta(ia: IA, g: Gioco, chi: String, cmd: Dictionary) -> Dictionary:
	var tipo: String = g.s["attesa"].get("tipo", "")
	if tipo in ["rischiera_sh", "rischiera_rh", "piazzamento"]:
		return {}
	var b := base(ia, g, chi)
	var mio := b.copia()
	if mio.esegui(chi, cmd) != "":
		return {}
	completa(ia, mio, chi)
	var cons := ia.decidi(b, chi)
	if cons.is_empty() or Tutorial.norm(cons) == Tutorial.norm(cmd):
		return {"voto": "ottima", "testo": ["È la stessa mossa che avrei scelto io."] + Analisi.spiega(b, mio, chi, 2)}
	var suo := b.copia()
	if suo.esegui(chi, cons) != "":
		return {}
	completa(ia, suo, chi)
	var vm := ia.valuta(mio, chi)
	var vs := ia.valuta(suo, chi)
	var diff := vs - vm
	if diff < 1.5:
		return {"voto": "buona", "testo": ["Buona scelta: vale quanto la mia alternativa (%s)." % Analisi.descrivi(b, chi, cons)] + Analisi.spiega(b, mio, chi, 2)}
	var t := ["Io avrei scelto: %s." % Analisi.descrivi(b, chi, cons)]
	var d := Analisi.spiega(mio, suo, chi, 3)
	if d.is_empty():
		t.append("La differenza è piccola ma si accumula nei turni successivi.")
	else:
		t.append("Rispetto alla tua mossa, la mia:")
		t += d
	return {"voto": "debole" if diff >= 5.0 else "buona", "testo": t}

static func _generica(g: Gioco, chi: String, cmd: Dictionary) -> String:
	var tipo: String = g.s["attesa"].get("tipo", "")
	if tipo == "azione":
		if cmd.get("op", "") == "singolo":
			return "Un Piano Singolo costa poco e ti rende Primo Disponibile alla prossima carta: sarai tu a scegliere per primo."
		if cmd.get("op", "") == "passa":
			return "Passare fa guadagnare Scellini senza esporsi: utile quando la carta non offre nulla di buono."
		if cmd.get("op", "") == "pd":
			return "Piani e Azioni dà il massimo rendimento in questo turno, al prezzo di lasciare all'avversario la scelta successiva."
	return "Non cambia molto subito, ma prepara le mosse successive."

## Promemoria strategico per l'inizio di un turno di 'chi'.
static func promemoria(g: Gioco, chi: String) -> String:
	var n := Analisi.carte_a_ispezione(g)
	var sub := g.comuni_sottomessi()
	var f := int(g.s["favore"])
	var t := ""
	if n <= 2:
		if chi == RH:
			t = "L'Ispezione è vicina (%d carte) e ci sono %d Comuni Sottomessi: ogni Donazione ora vale un passo di Giustizia. Metti al sicuro Robin Hood." % [n, sub]
		else:
			t = "L'Ispezione è vicina (%d carte) e ci sono %d Comuni Sottomessi: con 5 il Favore va verso l'Ordine. Rimetti in riga i Comuni dove hai più Scagnozzi." % [n, sub]
	elif f >= 3 and chi == SH:
		t = "Il Favore è a %s: se arriva a 5 durante un'Ispezione vince Robin Hood. Colpisci gli Accampamenti e cattura Robin Hood." % g.favore_testo()
	elif f <= -3 and chi == RH:
		t = "Il Favore è a %s: se arriva a 5 di Ordine durante un'Ispezione vince lo Sceriffo. Servono Donazioni e Accampamenti." % g.favore_testo()
	return t
