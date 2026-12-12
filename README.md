# Un'Impresa di Robin Hood — versione digitale

Versione digitale amatoriale di **A Gest of Robin Hood** (GMT Games, 2024, di Fred Serval), il COIN per due
giocatori: Robin Hood e l'Allegra Compagnia contro lo Sceriffo di Nottingham. Fatta in Godot 4.7.

**Gioca:** https://tannoiser2.github.io/Robin-Hood/

## Cosa c'è

- **Regole complete**: Piani, Azioni, tutti i 32 Eventi (Fortuna e Ispezioni comprese), i 12 Viaggiatori,
  Carri, Prigione, Ispezione Reale in cinque fasi, errata e FAQ ufficiali (aprile 2025).
- **Carte in italiano con la grafica originale**: titoli e testi riscritti sulle carte del modulo TTS
  (`tools/componi_carte.py`), con le traduzioni del regolamento italiano.
- **Tabellone in italiano**: le scritte inglesi del tabellone sono ricostruite con l'inpainting e riscritte in
  italiano con caratteri simili (`tools/traduci_tabellone.py`).
- **Vista 2D e 3D**: tabellone originale in piano, oppure sul tavolo con i pezzi in legno (cilindri ottagonali,
  cunei, dischi). Zoom, spostamento e rotazione anche col tocco su iPad.
- **Robin Hood nascosto**: lo Sceriffo (umano o IA) non sa quale pezzo sia Robin Hood.
- **IA** per entrambi i lati (tre livelli), a simulazioni con valutazione basata sui consigli strategici
  raccolti in rete; lo Sceriffo IA non conosce la posizione di Robin Hood.
- **Modi**: contro l'IA, due giocatori sullo stesso schermo (con la «tenda» al cambio lato), IA contro IA,
  **TV e telefoni** con QR code (sul telefono niente mappa, Robin Hood vede solo lì dove si nasconde),
  **online** con un amico. Salvataggio automatico locale e su Firebase.
- **Tutorial guidato** passo passo: la prima Ballata del Manuale di Apprendimento, con dadi e Viaggiatori
- **Tutorial «come si vince»**: la prima Ballata del Manuale, con il perché tattico e la lezione strategica di ogni mossa; se provi una mossa diversa il Maestro la confronta con quella del manuale e puoi proseguire libero contro l'IA
- **Il Maestro** nelle partite: «Consiglio e perché» propone la mossa con le sue ragioni, commenta le tue mosse confrontandole con la sua, ricorda le scadenze strategiche (Ispezione, soglie dei Disordini); probabilità di successo delle Rapine
- **Scuola di strategia**: 8 situazioni (4 per Robin Hood, 4 per lo Sceriffo) con tre risposte spiegate e l'esito sul tabellone
  del Manuale; poi si continua contro l'IA.
- **Regolamento** consultabile in gioco, capitolo per capitolo, con chiarimenti ufficiali e consigli.
- **Replay** continuo della partita.

## Struttura

```
scripts/   gioco.gd (regole), ia.gd, mappa.gd, disposizione.gd, tavola2d.gd, tavola3d.gd,
           main.gd (interfaccia), tutorial.gd, regolamento.gd, rete.gd, tema.gd, widget.gd
assets/    carte italiane, tabellone tradotto, pedine, font, dati delle carte
web/       pagina del browser, telefono (HTML/JS leggero), ponte con Firebase
tests/     prove.gd (regole + Eventi + partite IA), prova_tutorial.gd, schermata.gd
tools/     costruzione web, ricomposizione carte e tabellone, controllo dei glifi
```

Prove: `godot --headless --path . -s res://tests/prove.gd`

Pubblicazione: a mano (Actions → Pubblica → Run workflow) o con un commit che contiene `[pubblica]`.

## Note legali

A Gest of Robin Hood © 2024 GMT Games. Progetto amatoriale a scopo personale. Grafica e testi originali
appartengono a GMT Games e ai rispettivi autori.
