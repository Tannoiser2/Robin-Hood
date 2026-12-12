class_name Tutorial
extends RefCounted
## Partita guidata: la prima Ballata del Manuale di Apprendimento, mossa per mossa.
## Si gioca entrambi i lati; per ogni decisione il riquadro spiega che cosa fare e perché,
## evidenzia gli spazi e accetta solo la mossa prevista (oppure la fa con «Fallo per me»).
## Dadi e Viaggiatori sono quelli del Manuale. Alla fine si continua liberamente contro l'IA.

var passo := 0
var finito := false
var deviazione := {}   ## {chi, cmd, tua[], manuale[]}: il giocatore ha scelto una mossa diversa
var scheda_vista := 0

const PASSI := [
	{"chi": "rh", "tipo": "piazzamento", "cmd": {"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"},
	 "perche": "Piazzare la banda è già una scelta strategica: Shire Wood ha l'Accampamento (lì Reclutare dà 2 Compari), Southwell Forest è a un passo da Nottingham e dalle Strade dei Carri, Remston è In Rivolta e quindi lì Reclutare non costa Sottomissione. Mettere Robin Hood dove c'è più gente lo confonde tra i Compari.",
	 "strategia": "Robin Hood vince spingendo il Favore verso la Giustizia, soprattutto in tre modi: tenere pochi Comuni Sottomessi quando arriva l'Ispezione Reale (ogni Ballata), costruire Accampamenti (+1 Giustizia ciascuno) e Rapinare i Tributi. Lo Sceriffo vince facendo l'opposto: 5 o più Comuni Sottomessi all'Ispezione, Carri che arrivano a Nottingham, Robin Hood in Prigione.",
	 "titolo": "Benvenuto a Sherwood",
	 "testo": "Tu guidi entrambe le parti per imparare. Robin Hood vuole la GIUSTIZIA, lo Sceriffo l'ORDINE: il cilindro rosso del Favore Reale sul tracciato a sinistra decide chi vince (a 5 durante un'Ispezione Reale si vince subito, altrimenti conta il lato alla fine della terza Ballata).\n\nPrima mossa: Robin Hood dispone la banda, tutta Nascosta. Come nel Manuale: Robin Hood e un Compare a Shire Wood, un Compare a Southwell Forest e uno a Remston. Usa i contatori e premi «Conferma la banda»."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "evento"},
	 "perche": "Prendere l'Evento quando è buono per te e gratis è quasi sempre conveniente: Little John regala un Compare e 2 Scellini senza spendere nulla. Scegliere l'Evento lascia allo Sceriffo solo Piano Singolo o Piani e Azioni.",
	 "strategia": "L'Iniziativa conta quanto le azioni: chi sceglie per primo decide che cosa resta all'altro. Valuta sempre la carta per entrambi: a volte si prende un Evento solo per toglierlo all'avversario.",
	 "titolo": "Turno 1 · La carta Evento",
	 "testo": "È uscita Little John. In alto a sinistra il numero di Carri da muovere (nessuno ora). Robin Hood è Primo Disponibile e sceglie fra tre caselle del tracciato dell'Iniziativa: Piano Singolo, Evento o Piani e Azioni (oppure passa per 1 Scellino).\n\nLa parte chiara dell'Evento aiuta Robin Hood: scegli «Evento»."},
	{"chi": "rh", "tipo": "evento", "cmd": {"p": {}},
	 "perche": "Il costo dell'Evento è Rivelare Robin Hood. All'inizio della partita non ci sono Scagnozzi in Shire Wood, quindi il rischio è basso: per Catturarlo lo Sceriffo dovrebbe prima Pattugliare lì.",
	 "strategia": "Robin Hood Rivelato è prezioso per lo Sceriffo (+1 Ordine se va in Prigione). Rivelalo solo dove gli Scagnozzi non possono arrivare subito, e programma come farlo sparire di nuovo (Muovere Furtivamente o Spavalderia).",
	 "titolo": "Leale compagno",
	 "testo": "Robin Hood si Rivela a Shire Wood, un nuovo Compare Nascosto lo raggiunge e la banda incassa 2 Scellini. Robin Hood Rivelato può essere Catturato: è un rischio calcolato. Premi «Esegui l'Evento»."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "pd"},
	 "perche": "Lo Sceriffo ha 9 Scellini e una mappa tranquilla: è il momento di investire. Piani e Azioni gli permette di agire in tre spazi e poi aggiungere un'Azione gratuita.",
	 "strategia": "All'inizio lo Sceriffo costruisce: Scagnozzi dove servono e Carri che portino soldi e Ordine. Più avanti dovrà alternare la caccia alla banda con la difesa dei Comuni Sottomessi.",
	 "titolo": "Tocca allo Sceriffo",
	 "testo": "Il Secondo Disponibile sceglie fra le caselle rimaste. Lo Sceriffo prende «Piani e Azioni»: un Piano in sino a tre spazi e poi un'Azione."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "assolda", "spazi": ["nottingham", "tuxford", "blyth"]},
	 "perche": "Nottingham con 6 Scagnozzi diventa la base delle Cavalcate e protegge il Tesoro. Tuxford e Blyth sono sulle Strade dei Carri: gli Scagnozzi lì potranno scortarli. Dove ci sono più Scagnozzi che Compari, Robin Hood non può Donare.",
	 "strategia": "Ogni Comune Sottomesso ben presidiato è un mattone dei 5 che servono all'Ispezione. Gli Scagnozzi però costano 2 Scellini per spazio: mettili dove proteggono qualcosa (Carri, Tesoro, Comuni contesi), non a caso.",
	 "titolo": "Reclutare Scagnozzi",
	 "testo": "Lo Sceriffo Recluta (2 Scellini a spazio): 4 Scagnozzi a Nottingham e 2 in ciascun Comune Sottomesso scelto. Scegli il Piano «Reclutare» e tocca Nottingham, Tuxford e Blyth, poi Esegui."},
	{"chi": "sh", "tipo": "gesta", "cmd": {"g": "confisca", "conf": [{"sp": "blyth", "t": "tra"}, {"sp": "tuxford", "t": "tal"}]},
	 "perche": "La Confisca è gratuita e mette sulla Strada due Carri: se arrivano a Nottingham danno Scellini e Ordine. La Trappola a Blyth è un'esca: Blyth è vicina alle Foreste di Robin Hood. Il prezzo è che Blyth e Tuxford diventano In Rivolta.",
	 "strategia": "Confiscare è un compromesso: guadagno futuro e Ordine dei Carri contro Comuni che passano In Rivolta e contano a favore di Robin Hood ai Disordini. Si fa presto, quando l'Ispezione è lontana e c'è tempo per rimettere in riga i Comuni.",
	 "titolo": "Confiscare",
	 "testo": "Ora un'Azione. I Carri sono la cassa dello Sceriffo: se arrivano a Nottingham danno Scellini e Ordine. Scegli «Confisca», tocca Blyth e Tuxford e dai un Carro Trappola a Blyth e un Carro Tallage a Tuxford. Il loro tipo resta segreto a Robin Hood, ma i due Comuni si ribellano: passano In Rivolta."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "tuxford", "i": 0, "scorta": true}]},
	 "perche": "Muovere il Carro verso Southwell Forest lo avvicina a Nottingham; la scorta aggiunge uno Scagnozzo che ne alza la difesa contro la Rapina (ogni Scagnozzo nello spazio si somma alla Difesa).",
	 "strategia": "Un Carro scortato fa due cose: si difende meglio e porta uno Scagnozzo dove vuoi tu, gratis. Ma una scorta può anche far sospettare una Trappola: lo Sceriffo bluffa con la scorta.",
	 "titolo": "Turno 2 · I Carri si muovono",
	 "testo": "Frate Tuck ha un Carro nell'angolo: lo Sceriffo muove un Carro di uno spazio lungo la Strada verso Nottingham, e può portarsi uno Scagnozzo di scorta. Sposta il Carro di Tuxford verso Southwell Forest, con la scorta."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "pd"},
	 "perche": "L'Evento Frate Tuck non serve ora (non ci sono Comuni Sottomessi con Compari). Piani e Azioni è il modo per crescere in tre spazi con un'Azione in più.",
	 "strategia": "Quando l'Evento è inutile, la vera scelta è fra Piano Singolo (meno resa, ma ti rende Primo) e Piani e Azioni (più resa, ma lascia allo Sceriffo il Piano Singolo e quindi l'Iniziativa).",
	 "titolo": "Rafforzare la banda",
	 "testo": "Robin Hood (Primo Disponibile, perché la casella Evento sta a sinistra di Piani e Azioni) non ama questo Evento. Sceglie «Piani e Azioni»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "recluta", "spazi": ["shire", "blyth", "tuxford"], "det": {"shire": "mm", "blyth": "mm", "tuxford": "mm"}},
	 "perche": "Reclutare a Shire Wood con l'Accampamento rende doppio; a Blyth e Tuxford i Compari entrano dove lo Sceriffo ha appena acceso la Rivolta con la Confisca, e lì sono vicini ai Carri.",
	 "strategia": "La banda deve essere numerosa e Nascosta per Rapinare (servono pezzi da Rivelare) e per Donare (servono almeno tanti Compari quanti Scagnozzi). Gli Accampamenti sono le «fabbriche» di Compari.",
	 "titolo": "Reclutare",
	 "testo": "Robin Hood Recluta (1 Scellino a spazio) dove non c'è Sottomissione: Foreste e Comuni In Rivolta. Con l'Accampamento di Shire Wood arrivano 2 Compari; a Blyth e Tuxford, appena ribellati, uno ciascuno. Scegli «Reclutare», tocca Shire Wood, Blyth e Tuxford lasciando «Compari», poi Esegui."},
	{"chi": "rh", "tipo": "gesta", "cmd": {"g": "voltagabbana", "sp": "blyth"},
	 "perche": "Voltagabbana toglie uno Scagnozzo e aggiunge un Compare: cambia di due il rapporto di forze a Blyth, per 1 solo Scellino, proprio dove passa il Carro.",
	 "strategia": "Ogni Scagnozzo in meno in un Comune rende più facili Rapine (Difesa più bassa) e Donazioni, e più difficile per lo Sceriffo rimettere il Comune Sottomesso.",
	 "titolo": "Voltagabbana",
	 "testo": "Un'Azione: in un Comune In Rivolta con un Compare, per 1 Scellino uno Scagnozzo scontento passa con Robin Hood. Scegli «Voltagabbana» e tocca Blyth."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "perche": "Robin Hood ha preso Piani e Azioni: allo Sceriffo restano Evento e Piano Singolo. Il Piano Singolo sta più a sinistra sull'Iniziativa: lo rende Primo alla carta successiva.",
	 "strategia": "Combinazione classica dello Sceriffo: un Piano Singolo ora per Rivelare (Pattugliare), poi da Primo Disponibile Catturare prima che la banda si nasconda.",
	 "titolo": "Un solo spazio",
	 "testo": "Allo Sceriffo restano Evento e Piano Singolo. Il Piano Singolo occupa la casella più a sinistra: alla prossima carta lo Sceriffo sarà Primo Disponibile. Scegli «Piano Singolo»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "pattuglia", "spazi": ["remston"], "det": {"mosse": [{"da": "mansfield", "a": "remston", "n": 1}, {"da": "bingham", "a": "remston", "n": 1}]}},
	 "perche": "A Remston c'è un Compare Nascosto: portando 2 Scagnozzi lo Rivela. Da solo Pattugliare non toglie nulla, ma prepara la Cattura del turno dopo.",
	 "strategia": "Pattugliare è l'occhio dello Sceriffo: senza Rivelare non si Cattura. Ricorda che nelle Foreste servono il doppio degli Scagnozzi, mentre nei Comuni ne basta uno per pezzo.",
	 "titolo": "Pattugliare",
	 "testo": "Pattugliare (2 Scellini) porta Scagnozzi da spazi adiacenti e Rivela un Compare per Scagnozzo (uno ogni due nelle Foreste). Scegli «Pattugliare», tocca Remston e porta 1 Scagnozzo da Mansfield e 1 da Bingham. Nottingham non è adiacente a Remston: c'è il fiume senza ponte."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "southwell", "i": 0, "scorta": false}, {"sp": "blyth", "i": 0, "scorta": true}]},
	 "perche": "Il Tallage di Southwell entra a Nottingham (+5 Scellini, +1 Ordine). Il Carro di Blyth (la Trappola) si avvicina, scortato, alla zona dove Robin Hood ha più Compari: è un'esca.",
	 "strategia": "Un Carro che arriva vale molto: 5 Scellini sono due turni di Reclutamento. Robin Hood deve decidere presto se intercettare i Carri, perché vicino a Nottingham sono più difesi.",
	 "titolo": "Turno 3 · Due Carri",
	 "testo": "Bandito Sociale chiede due Carri. Quello di Southwell entra a Nottingham (era un Tallage: +5 Scellini, +1 Ordine); quello di Blyth va a Tuxford con la scorta. Seleziona i due Carri e lascia la scorta solo a quello di Blyth."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "pd"},
	 "perche": "Lo Sceriffo, Primo Disponibile, usa l'Iniziativa che si era preparato con il Piano Singolo.",
	 "strategia": "Essere Primi significa poter colpire prima che l'avversario reagisca: il Compare Rivelato a Remston è ancora lì.",
	 "titolo": "Lo Sceriffo colpisce",
	 "testo": "Ora lo Sceriffo è Primo Disponibile. Sceglie «Piani e Azioni»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "cattura", "spazi": ["remston"]},
	 "perche": "A Remston 2 Scagnozzi in un Comune In Rivolta Catturano un solo pezzo (servono due Scagnozzi per pezzo), proprio il Compare Rivelato. Catturare è gratis.",
	 "strategia": "Ogni Compare in Prigione resta fuori a lungo: all'Ispezione esce solo metà dei prigionieri. Lo Sceriffo vince la guerra di logoramento se cattura con regolarità.",
	 "titolo": "Catturare",
	 "testo": "Catturare è gratis: ogni Scagnozzo toglie un pezzo Rivelato (in un Comune In Rivolta ne servono due). A Remston ci sono 2 Scagnozzi e il Compare Rivelato: va in Prigione. Scegli «Catturare» e tocca Remston."},
	{"chi": "sh", "tipo": "gesta", "cmd": {"g": "disperdere", "sp": "blyth"},
	 "perche": "Blyth è già In Rivolta, quindi Disperdere non peggiora i Disordini, e toglie i 2 Compari (anche Nascosti!) che Robin Hood aveva appena messo lì.",
	 "strategia": "Disperdere è l'unico modo dello Sceriffo per togliere pezzi Nascosti senza Pattugliare: costoso (3 Scellini) e rende il Comune ribelle, quindi va usato dove la Rivolta c'è già.",
	 "titolo": "Disperdere",
	 "testo": "Disperdere (3 Scellini) scaccia sino a due pezzi da un Comune con Scagnozzi, anche Nascosti, e lo lascia In Rivolta. Blyth è già In Rivolta: nessun danno per lo Sceriffo. Scegli «Disperdere» e tocca Blyth."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "perche": "Robin Hood deve rimettere la banda in posizione prima che i Carri arrivino. Il Piano Singolo lo rende Primo alla prossima carta: potrà Rapinare per primo.",
	 "strategia": "Quando l'avversario ha colpito, il Piano Singolo è la risposta economica: ti rimette davanti nell'Iniziativa per il turno decisivo.",
	 "titolo": "Riprendere terreno",
	 "testo": "Robin Hood perde presenza. Sceglie un «Piano Singolo»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "furtivo", "det": {"mosse": [{"da": "shire", "a": "southwell", "n": 1}, {"da": "shire", "a": "blyth", "n": 2}, {"da": "shire", "a": "mansfield", "n": 0, "rh": true}]}},
	 "perche": "Un solo spazio di partenza, tre destinazioni: Southwell (dove arriverà il Carro), Blyth (di nuovo presente), Mansfield (Robin Hood da solo, Sottomesso e senza Scagnozzi: entra Nascosto). Tutti i pezzi mossi tornano Nascosti, Robin Hood compreso.",
	 "strategia": "Muovere Furtivamente costa per spazio di partenza, non per pezzo: conviene muovere molti pezzi da pochi spazi. Ed è il modo di far sparire Robin Hood: dopo, lo Sceriffo non sa dove sia.",
	 "titolo": "Muovere Furtivamente",
	 "testo": "Si sceglie lo spazio di PARTENZA (Shire Wood) e poi da lì si muove dove si vuole negli spazi adiacenti: 1 Compare a Southwell Forest, 2 a Blyth e Robin Hood da solo a Mansfield. Chi si muove torna Nascosto (a meno di entrare in uno spazio Sottomesso con più di 3 pezzi in tutto): lo Sceriffo non saprà più dov'è Robin Hood. Un Compare resta a guardia dell'Accampamento."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "tuxford", "i": 0, "scorta": true}]},
	 "perche": "Il Carro arriva in Southwell Forest con un secondo Scagnozzo di scorta: ora la Difesa sarebbe 2 Scagnozzi più quella del Carro.",
	 "strategia": "Lo Sceriffo sa che è una Trappola, Robin Hood no. Una scorta pesante su un Carro può voler dire «Tallage prezioso» oppure «Trappola»: è un bluff.",
	 "titolo": "Turno 4 · Esca o bluff?",
	 "testo": "Carri Veloci: un Carro. Lo Sceriffo porta il Carro di Tuxford a Southwell Forest, con la scorta: è un Carro Trappola, ma Robin Hood non lo sa."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "pd"},
	 "perche": "Robin Hood è Primo: ha la scelta migliore. L'Evento Carri Veloci non aiuta molto; Piani e Azioni permette tre Rapine e una Donazione.",
	 "strategia": "Un turno di Rapine in tre spazi è il motore economico di Robin Hood: i Viaggiatori danno Scellini e spesso Giustizia, i Carri tolgono soldi e Ordine allo Sceriffo.",
	 "titolo": "Tempo di rapine",
	 "testo": "Robin Hood è Primo Disponibile e abbocca: «Piani e Azioni»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "rapina", "spazi": ["southwell", "blyth", "mansfield"], "det": {"southwell": {"b": "carro", "ci": 0, "rivela": 2, "rh": false}, "blyth": {"b": "viaggiatore", "ci": 0, "rivela": 2, "rh": false}, "mansfield": {"b": "viaggiatore", "ci": 0, "rivela": 0, "rh": true}}},
	 "perche": "Rapina a Southwell: 2 Compari contro 2 Scagnozzi più la Difesa del Carro (0, o 2 se Trappola), dado verde in Foresta. Contro un Carro normale serve +1 o più (4 casi su 6); contro una Trappola serve +3. A Blyth contro un Viaggiatore e a Mansfield con Robin Hood, dove non ci sono Scagnozzi.",
	 "strategia": "Calcola sempre le probabilità: il dado verde (Foreste e Comuni In Rivolta) va da -1 a +3, il bianco (Comuni Sottomessi, Nottingham) da -2 a +2. Rapinare costa zero Scellini ma Rivela i Compari: fallo dove poi potrai nasconderli.",
	 "titolo": "Rapinare",
	 "testo": "La Rapina è gratis, in sino a tre spazi con Compari Nascosti. Per ognuno si sceglie il bersaglio (Viaggiatore, Carro, o il Tesoro a Nottingham) e quanti Compari Rivelare: riesce se pezzi + dado superano Scagnozzi + Difesa. Dado verde nelle Foreste e nei Comuni In Rivolta, bianco altrove.\n\nTocca Southwell (il Carro, Rivela 2), Blyth (Viaggiatore, Rivela 2) e Mansfield (Viaggiatore con Robin Hood)."},
	{"chi": "rh", "tipo": "viaggiatore", "cmd": {"opz": "s"},
	 "perche": "I Monaci hanno Difesa 0 e a Blyth non ci sono Scagnozzi: con 2 Compari la Rapina riesce già con un dado -1. Si può osare l'opzione ricca (3 Scellini e una Vittima).",
	 "strategia": "L'opzione bassa del Viaggiatore va presa quando le probabilità sono alte: rende di più ma punisce il fallimento (qui il Comune tornerebbe Sottomesso).",
	 "titolo": "I Monaci",
	 "testo": "A Southwell era una Trappola: +2 di Difesa e 2 Scagnozzi, il dado ha dato +2 e non basta. I rapinatori finiscono in Prigione.\n\nA Blyth passano i Monaci (Difesa 0). Ogni Viaggiatore ha due opzioni: sopra la più sicura, sotto la più ricca ma pericolosa. Scegli «Punizione brutale!»."},
	{"chi": "rh", "tipo": "viaggiatore", "cmd": {"opz": "s"},
	 "perche": "Pagare 3 Scellini per Retford In Rivolta più un Accampamento (+1 Giustizia) è un affare: un Accampamento con Reclutare costerebbe un turno, e Retford è lontana dagli Scagnozzi.",
	 "strategia": "Gli Accampamenti nei Comuni lontani da Nottingham sono difficili da raggiungere per lo Sceriffo: diventano basi sicure.",
	 "titolo": "Richard at the Lea",
	 "testo": "Successo: 3 Scellini e i Monaci finiscono tra le Vittime. A Mansfield arriva Richard at the Lea: invece di tirare il dado bianco, Robin Hood gli presta 3 Scellini. Retford si ribella, nasce un Accampamento (+1 Giustizia) e la carta esce dal gioco. Scegli «Prestito di denaro»."},
	{"chi": "rh", "tipo": "gesta", "cmd": {"g": "donare", "spazi": ["mansfield"]},
	 "perche": "Mansfield è Sottomesso e senza Scagnozzi: con Robin Hood lì si può Donare per 2 Scellini e portarlo In Rivolta. Un Comune Sottomesso in meno conta all'Ispezione.",
	 "strategia": "Donare è l'arma principale contro i 5 Comuni Sottomessi dello Sceriffo. Conviene farlo vicino all'Ispezione, quando lo Sceriffo ha meno tempo per rimediare.",
	 "titolo": "Donare",
	 "testo": "Con un'Azione Robin Hood Dona: 2 Scellini per Comune Sottomesso con almeno tanti Compari quanti Scagnozzi, che passa In Rivolta. Scegli «Donare», tocca Mansfield e conferma."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "passa", "box": "evento"},
	 "perche": "Lo Sceriffo ha pochi Scellini. Passare sulla casella Evento dà 2 Scellini e, poiché Robin Hood è sulla casella Piani e Azioni (più a destra), lo Sceriffo sarà comunque Primo.",
	 "strategia": "Passare non è perdere un turno: è un investimento. Sulla casella Piani e Azioni lo Sceriffo prende 3 Scellini, e scegliere la casella giusta decide chi sarà Primo.",
	 "titolo": "Passare",
	 "testo": "Lo Sceriffo è a corto di Scellini e passa: mettendo il cilindro sulla casella Evento prende 2 Scellini e sarà comunque Primo Disponibile. Premi «Evento +2 Scell.» sotto «Oppure passa»."},
	{"chi": "sh", "tipo": "ev_scelta", "cmd": {"p": {"si": false}},
	 "perche": "Con solo una Vittima, spostare un Cavaliere tra le Vittime non basterebbe ad arrivare a 4: il Favore andrebbe comunque verso la Giustizia. Meglio tenere il Cavaliere (Difesa 2) nel mazzo, dove è un Viaggiatore difficile da Rapinare.",
	 "strategia": "Gli Eventi Fortuna si possono prevedere: Regina Eleonora premia chi ha fatto molte Vittime. Robin Hood che Rapina con l'opzione ricca prepara un rischio futuro.",
	 "titolo": "Turno 5 · Evento Fortuna",
	 "testo": "Regina Eleonora ha la ruota della fortuna: nessuno sceglie azioni, si esegue il testo e basta, senza cambiare chi è Primo. Lo Sceriffo potrebbe mandare un Cavaliere tra le Vittime, ma rinuncia: con meno di 4 Vittime il Favore va verso la Giustizia. Scegli «No» e conferma."},
	{"chi": "sh", "tipo": "carri", "cmd": {"mosse": [{"sp": "southwell", "i": 0, "scorta": false}]},
	 "perche": "La Trappola arriva a Nottingham: +2 Scellini e +1 Ordine. Anche un Carro poco ricco serve: ogni Carro che arriva sposta il Favore.",
	 "strategia": "Lo Sceriffo guadagna Ordine anche solo portando i Carri a casa: per questo Robin Hood deve almeno minacciarli.",
	 "titolo": "Turno 6 · La Trappola arriva",
	 "testo": "Imboscata: un Carro. La Trappola entra a Nottingham: +2 Scellini e +1 Ordine. I Carri arrivati vanno nella casella dei Carri Usati fino alla prossima Ispezione."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "pd"},
	 "perche": "Robin Hood si è Rivelato a Mansfield, in un Comune vicino a Nottingham: è il bersaglio ideale. Lo Sceriffo prende Piani e Azioni per Pattugliare in tre spazi.",
	 "strategia": "Catturare Robin Hood vale +1 Ordine e toglie alla banda Ispirare e la sua forza nelle Rapine. Ogni volta che Robin Hood è Rivelato vicino ai tuoi Scagnozzi, valuta la caccia.",
	 "titolo": "Caccia a Robin Hood",
	 "testo": "Lo Sceriffo sceglie «Piani e Azioni»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "pattuglia", "spazi": ["mansfield", "shire", "tuxford"], "det": {"mosse": [{"da": "nottingham", "a": "mansfield", "n": 1}, {"da": "remston", "a": "mansfield", "n": 1}, {"da": "southwell", "a": "shire", "n": 2}]}},
	 "perche": "A Mansfield 2 Scagnozzi accanto a Robin Hood Rivelato preparano la Cattura; a Shire Wood 2 Scagnozzi Rivelano un Compare vicino all'Accampamento; a Tuxford si Rivela senza muovere.",
	 "strategia": "Una Pattuglia ampia prepara Catture in più spazi: l'avversario non può nascondere tutto con un solo turno.",
	 "titolo": "Pattuglia su tre spazi",
	 "testo": "Pattuglia a Mansfield (1 Scagnozzo da Nottingham e 1 da Remston), a Shire Wood (2 da Southwell Forest: nella Foresta ne servono due per Rivelare un Compare) e a Tuxford senza muovere nessuno, solo per Rivelare. Costa 6 Scellini."},
	{"chi": "sh", "tipo": "gesta", "cmd": {"g": "cavalcata", "sp": "retford", "n": 2},
	 "perche": "La Cavalcata è gratuita e porta 2 Scagnozzi a Retford, dove Robin Hood ha l'Accampamento: è una minaccia futura e un passo per rimettere Retford in riga.",
	 "strategia": "La Cavalcata permette di colpire lontano da Nottingham senza spendere: usala per presidiare i Comuni chiave in vista dell'Ispezione.",
	 "titolo": "Cavalcata",
	 "testo": "Cavalcata: sino a 4 Scagnozzi da Nottingham verso un Comune qualsiasi, anche lontano. Scegli «Cavalcata», regola 2 Scagnozzi e tocca Retford."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "perche": "Robin Hood è Rivelato a Mansfield con 2 Scagnozzi: se lo Sceriffo fosse Primo lo Catturerebbe. Un Piano Singolo basta a toglierlo di lì.",
	 "strategia": "Salvare Robin Hood vale più di quasi ogni altra mossa: in Prigione costa un Ordine e la banda perde il suo capo.",
	 "titolo": "Fuga",
	 "testo": "Robin Hood, Rivelato a Mansfield fra due Scagnozzi, rischia la Cattura. «Piano Singolo»!"},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "furtivo", "det": {"mosse": [{"da": "mansfield", "a": "remston", "n": 0, "rh": true}]}},
	 "perche": "Robin Hood va a Remston, In Rivolta, dove c'è un solo Scagnozzo: non basta per Catturarlo (servono due Scagnozzi per pezzo nei Comuni In Rivolta). E torna Nascosto.",
	 "strategia": "Nascondersi nei Comuni In Rivolta è più sicuro: lo Sceriffo ha bisogno del doppio degli Scagnozzi per Catturare.",
	 "titolo": "Sparire nella folla",
	 "testo": "Muovi Furtivamente Robin Hood da Mansfield a Remston: torna Nascosto. Partenza Mansfield, arrivo Remston, «Con Robin Hood»."},
	{"chi": "rh", "tipo": "azione", "cmd": {"op": "pd"},
	 "perche": "La Grande Fuga libererebbe due Compari, ma Rivelati accanto a Nottingham e quindi facili da riprendere. Meglio consolidare gli Accampamenti prima dell'Ispezione.",
	 "strategia": "Prima di un'Ispezione la priorità è il Favore: Accampamenti, Comuni In Rivolta, Robin Hood al sicuro. I Compari in Prigione torneranno in parte da soli.",
	 "titolo": "Turno 7 · Accampamenti",
	 "testo": "La Grande Fuga sarebbe allettante, ma gli Accampamenti sono minacciati. «Piani e Azioni»."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "recluta", "spazi": ["blyth", "shire", "retford"], "det": {"blyth": "campo", "shire": "mm", "retford": "mm"}},
	 "perche": "A Blyth un Compare diventa un Accampamento: +1 Giustizia e un rifugio. Shire Wood e Retford, con l'Accampamento, danno 2 Compari ciascuno: la banda cresce in fretta.",
	 "strategia": "Tre spazi con Accampamento sono una macchina: ogni Reclutamento lì vale doppio, e all'Ispezione la banda può rifugiarvisi.",
	 "titolo": "Un Accampamento a Blyth",
	 "testo": "Recluta a Blyth scegliendo «Accampamento» (un Compare diventa un Accampamento: +1 Giustizia), e a Shire Wood e Retford, dove gli Accampamenti danno 2 Compari ciascuno."},
	{"chi": "rh", "tipo": "gesta", "cmd": {"g": "ispirare", "sp": "remston"},
	 "perche": "Remston è già In Rivolta: Ispirare dà direttamente +1 Giustizia. Robin Hood si Rivela, ma con un solo Scagnozzo nel Comune In Rivolta non può essere Catturato.",
	 "strategia": "Ispirare è il modo più diretto di spostare il Favore. Il momento giusto è quando Robin Hood è al sicuro anche da Rivelato.",
	 "titolo": "Ispirare",
	 "testo": "Robin Hood Nascosto in un Comune si Rivela e Ispira: se è Sottomesso passa In Rivolta, se è già In Rivolta il Favore va di un passo verso la Giustizia. Scegli «Ispirare» e tocca Remston."},
	{"chi": "sh", "tipo": "azione", "cmd": {"op": "singolo"},
	 "perche": "Lo Sceriffo ha solo Evento e Piano Singolo; La Grande Fuga sarebbe un Evento per Robin Hood. Un Piano Singolo gli permette di sistemare un Comune.",
	 "strategia": "Anche un Piano Singolo a fine Ballata può cambiare i Disordini: conta i Comuni Sottomessi prima di ogni Ispezione.",
	 "titolo": "Ristabilire l'ordine",
	 "testo": "A Remston c'è un solo Scagnozzo: non basta per Catturare in un Comune In Rivolta. Lo Sceriffo sceglie «Piano Singolo»."},
	{"chi": "sh", "tipo": "piano", "cmd": {"piano": "assolda", "spazi": ["mansfield"]},
	 "perche": "Mansfield è In Rivolta, ma ci sono 2 Scagnozzi e nessun Compare (Robin Hood è andato via): Reclutare lo riporta Sottomesso. Sono 3 Comuni Sottomessi invece di 2: all'Ispezione il Favore va di un passo verso la Giustizia invece che di due.",
	 "strategia": "La regola d'oro dello Sceriffo: quando l'Ispezione si avvicina, rimetti Sottomessi i Comuni dove hai più Scagnozzi. Ogni Comune fa la differenza fra le soglie.",
	 "titolo": "Rimettere in riga Mansfield",
	 "testo": "Reclutare in un Comune In Rivolta dove gli Scagnozzi superano i Compari lo rende Sottomesso (senza nuovi Scagnozzi). Scegli «Reclutare» e tocca Mansfield."},
	{"chi": "rh", "tipo": "piano", "cmd": {"piano": "rapina", "spazi": ["shire"], "det": {"shire": {"b": "viaggiatore", "ci": 0, "rivela": 2, "rh": false}}},
	 "perche": "Fase della Furbizia: la Rapina è gratuita e i Compari Rivelati verranno comunque Nascosti nel Rischieramento: non c'è rischio a tentarla.",
	 "strategia": "All'Ispezione Robin Hood incassa dagli Accampamenti in Foresta, Rapina un'ultima volta e Dona: arriva al nuovo ciclo con soldi e pezzi Nascosti.",
	 "titolo": "Ispezione Reale",
	 "testo": "Fine della Ballata. Fase dei Disordini: 3 Comuni Sottomessi, +1 Giustizia (con 5 o più sarebbe andato verso l'Ordine). Nessuno è a 5: si continua.\n\nFase della Furbizia: Robin Hood incassa 1 Scellino per Accampamento in Foresta e può Rapinare in uno spazio. Rapina a Shire Wood un Viaggiatore, Rivelando i 2 Compari Nascosti."},
	{"chi": "rh", "tipo": "viaggiatore", "cmd": {"opz": "u"},
	 "perche": "2 Compari più dado contro 2 Scagnozzi più Difesa 2: serve +3, una sola faccia del dado verde su sei. Con l'opzione ricca un fallimento manderebbe i Compari in Prigione.",
	 "strategia": "Più bassa è la probabilità, più devi scegliere l'opzione sicura: il guadagno atteso non vale la perdita di pezzi.",
	 "titolo": "Prudenza",
	 "testo": "Un Nobile Cavaliere (Difesa 2) con 2 Scagnozzi: serve un +3. Meglio l'opzione sicura, «Passo d'arme»: se fallisce non succede niente."},
	{"chi": "sh", "tipo": "rischiera_sh", "cmd": {"mosse": [{"da": "blyth", "a": "newark", "n": 1}, {"da": "retford", "a": "newark", "n": 1}, {"da": "tuxford", "a": "newark", "n": 1}, {"da": "shire", "a": "bingham", "n": 2}, {"da": "remston", "a": "mansfield", "n": 1}]},
	 "perche": "Gli Scagnozzi dei Comuni In Rivolta e delle Foreste devono andare in spazi Sottomessi: lo Sceriffo li concentra a Newark, Bingham e Mansfield per difenderli nella prossima Ballata.",
	 "strategia": "Il Rischieramento è il momento di preparare la prossima Ispezione: rinforza i Comuni Sottomessi che vuoi conservare.",
	 "titolo": "Governo e Rischieramento",
	 "testo": "Metà dei prigionieri è tornata libera; lo Sceriffo ha riscosso 1 Scellino per spazio Sottomesso e i Comuni In Rivolta hanno perso metà degli Scagnozzi. Ora gli Scagnozzi in Comuni In Rivolta e Foreste devono andare in spazi Sottomessi. Premi «Decido io» per farlo a mano, oppure «Fallo per me»: 3 a Newark, 2 a Bingham, 1 a Mansfield."},
	{"chi": "rh", "tipo": "rischiera_rh", "cmd": {"mosse": [{"da": "tuxford", "a": "blyth", "n": 1, "rh": false}, {"da": "remston", "a": "shire", "n": 0, "rh": true}]},
	 "perche": "Il Compare di Tuxford si rifugia nell'Accampamento di Blyth, Robin Hood torna a Shire Wood. Con lo scambio segreto puoi confondere ancora di più lo Sceriffo.",
	 "strategia": "Ogni Ballata ricomincia: Robin Hood è di nuovo Primo e tutta la banda è Nascosta. Ora sai perché si fanno le mosse: proseguendo, il Maestro commenterà ogni tua scelta.",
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
		m.maestro_on = true
		m.commenta_on = true
		m._avviso("Prima Ballata completata! Ora giochi libero contro lo Sceriffo IA: il Maestro commenta le tue mosse.", Tema.ORO_HI)
		m.tutorial = null

func ammesso(m, chi: String, cmd: Dictionary) -> bool:
	var p := atteso(m)
	if p.is_empty():
		return true
	if _uguali(p["cmd"], cmd, p["tipo"]):
		m.g.s["tut_fatti"] = passo + 1
		passo += 1
		deviazione = {}
		return true
	_confronta(m, chi, cmd, p)
	m.sel = {}
	m.picker = {}
	m._ricostruisci()
	return false

## Il giocatore ha scelto una strada diversa dal manuale: confronta le due mosse con il Maestro.
func _confronta(m, chi: String, cmd: Dictionary, p: Dictionary) -> void:
	var g: Gioco = m.g
	var mia := g.copia()
	if mia.esegui(chi, cmd) != "":
		m._avviso("Questa mossa non è valida.", Tema.ERR)
		return
	Maestro.completa(m.ia, mia, chi)
	var man := g.copia()
	man.esegui(chi, p["cmd"].duplicate(true))
	Maestro.completa(m.ia, man, chi)
	var tua := Analisi.spiega(g, mia, chi, 3)
	var diff := Analisi.spiega(mia, man, chi, 3)
	var vm: float = m.ia.valuta(mia, chi)
	var vs: float = m.ia.valuta(man, chi)
	var giudizio := ""
	if vm >= vs - 1.0:
		giudizio = "La tua idea regge: secondo il Maestro vale quanto la mossa del manuale, o anche di più."
	elif vm >= vs - 5.0:
		giudizio = "La tua mossa è giocabile, ma la mossa del manuale rende un po' di più."
	else:
		giudizio = "La mossa del manuale è nettamente migliore."
	deviazione = {"chi": chi, "cmd": cmd, "giudizio": giudizio,
		"mossa": Analisi.descrivi(g, chi, cmd), "tua": tua, "manuale": diff}
	scheda_vista = 0

## Il riquadro del Maestro durante il tutorial.
func maestro(m) -> void:
	if not deviazione.is_empty():
		var t1 := "Hai scelto: %s.\n%s" % [deviazione["mossa"], deviazione["giudizio"]]
		if not deviazione["tua"].is_empty():
			t1 += "\nEffetti della tua mossa: " + " ".join(deviazione["tua"])
		var t2 := "\n".join(deviazione["manuale"]) if not deviazione["manuale"].is_empty() else "Le due mosse portano a posizioni simili."
		m._maestro_scheda = scheda_vista
		m._maestro_mostra("Il Maestro · un'altra strada", [["La tua mossa", t1], ["Il manuale invece", t2]], [
			["Torno alla mossa del manuale", func(): deviazione = {}; m._ricostruisci()],
			["Tengo la mia e gioco libero", func(): _libero(m)]])
		return
	var p := atteso(m)
	if p.is_empty():
		m._maestro_mostra("", [])
		return
	m._maestro_mostra("Il Maestro · %d/%d" % [passo + 1, PASSI.size()], [["Perché (tattica)", p.get("perche", "")], ["Lezione strategica", p.get("strategia", "")]])

## Abbandona la traccia del manuale: la mossa scelta viene giocata e la partita prosegue contro l'IA.
func _libero(m) -> void:
	var chi: String = deviazione["chi"]
	var cmd: Dictionary = deviazione["cmd"]
	deviazione = {}
	finito = true
	m.tutorial = null
	m.umani = {"rh": "locale", "sh": "ia"} if chi == "rh" else {"rh": "ia", "sh": "locale"}
	m.maestro_on = true
	m.commenta_on = true
	m._avviso("Giochi libero come %s: il Maestro commenterà le tue mosse." % ("Robin Hood" if chi == "rh" else "lo Sceriffo"), Tema.ORO_HI)
	m.manda(cmd)

func _uguali(a, b, tipo: String) -> bool:
	if tipo == "rischiera_sh" or tipo == "rischiera_rh":
		return true
	return norm(a) == norm(b)

## Forma canonica di un comando: chiavi ordinate, valori vuoti o falsi tolti, numeri interi.
static func norm(x) -> String:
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
			r.append(str(kk) + "=" + norm(v))
		return "{" + ",".join(r) + "}"
	if x is Array:
		var r := []
		for v in x:
			r.append(norm(v))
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
	v.add_child(Tema.paragrafo("Il perché di questa mossa è nel riquadro del Maestro. Puoi anche provare una mossa diversa: il Maestro la confronterà con questa.", 13, Tema.INK_DIM, 380))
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
