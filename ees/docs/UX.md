# EES — Documento UX e piano del tema

Obiettivo del sito: portare un cliente B2B a **chiedere un preventivo** o un **contatto tecnico**.
Tutto il resto (3D, animazioni, contenuti tecnici) serve a costruire fiducia lungo quel percorso.

---

## 1. Utenti

| Utente | Cosa cerca | Cosa lo convince |
|---|---|---|
| **Buyer / purchasing** | Un fornitore qualificabile in fretta: certificazioni scaricabili, capacità produttiva, contatto diretto. | PDF dei certificati a un clic, numeri concreti (2.000 commesse/anno, 3 linee SMT), loghi di clienti noti, un form che non fa perdere tempo. |
| **Ingegnere hardware** | Capire se EES regge il suo progetto: package, pitch, processi speciali, test coverage. | Dati tecnici verificabili (µBGA 0.4 mm, 01005, void < 2 %, copertura test > 98 %), DFM incluso, possibilità di allegare BOM/Gerber al primo contatto. |
| **Responsabile qualità** | Evidenze: sistema di gestione, IPC Classe 3, tracciabilità per seriale, gestione non conformità. | EN 9100 / ISO 9001 / 14001 / 45001 scaricabili, MES con seriale univoco, Manufacturing Data Package, operatori IPC Specialist e Trainer. |
| **Startup** | Un partner che parta da un'idea incompleta e la porti in serie senza ricominciare. | Prototipi in 48–72 h su linea dedicata, "stesso processo dal prototipo alla serie", tutela della proprietà intellettuale, tono diretto e non intimidatorio. |

## 2. Percorsi chiave (clic dalla home)

| Percorso | Clic | Come |
|---|---|---|
| "EES fa al caso mio?" | **1** | Card settori in home (2ª sezione dopo i loghi) → pagina settore. Oppure Menu → Settori → settore (2). |
| "Verificare certificazioni e qualità" | **1** | Fascia di fiducia nell'hero (badge EN 9100 / ISO 9001 / IPC) → Qualità e certificazioni. Il PDF EN 9100 è scaricabile **direttamente dall'hero** (CTA secondaria, 0 clic di navigazione). |
| "Chiedere un preventivo" | **1** | CTA "Richiedi un preventivo" sempre visibile (header desktop, barra fissa in basso su mobile) + form in fondo alla home (0 clic, solo scroll). |

## 3. Architettura delle pagine

Sito attuale (19 pagine, menu a 4 voci con 2 voci "finte" che puntano a `#`):

```
About ▸ Azienda · Struttura e capacità · Persone
Qualità ▸ Tracciabilità · Certificazioni · Tecnologie · Test · Supporto operativo · Progetti finanziati
Servizi
Settori ▸ 6 settori
Contatti           (+ "Chiedi un preventivo" → /consulenza, form diverso da /contatti)
```

Proposta (7 voci di primo livello, nessuna voce vuota):

```
Home
Servizi                     (panoramica del flusso unico + assistenza post vendita)
 ├─ Sviluppo e prototipazione   ← Servizi §01–03
 ├─ Produzione                  ← Servizi §04,05,08 + Struttura e capacità + Tecnologie
 └─ Test e analisi              ← Servizi §06–07 + Test
Settori                     (panoramica)
 └─ Aerospazio e difesa · Automotive · Biomedicale · Ferroviario · Industriale · Ricerca e innovazione
Qualità e certificazioni    ← Certificazioni + parte "certificazioni" di Persone
Tracciabilità               ← Tracciabilità (+ timeline sviluppo → produzione → test)
Chi siamo                   ← Azienda + Persone + Progetti finanziati
Contatti / Richiedi preventivo  ← Contatti + Consulenza (un solo form)
```

Motivazioni:

- **About e Qualità non erano pagine** ma contenitori `#`: su mobile e da tastiera sono un vicolo cieco. Le loro sottopagine diventano pagine vere o confluiscono altrove.
- **Tecnologie e Struttura e capacità ripetono gli stessi testi** (reflow 24 zone, Vapour Phase) → accorpati in *Produzione*, dove l'ingegnere li cerca.
- **Test** e le voci *Ispezione & X-Ray* / *Test Engineering* dei Servizi parlano della stessa cosa → *Test e analisi*.
- I 9 servizi in un'unica pagina lunga (9 minuti di lettura) sono raggruppati nelle **3 fasi** del flusso, che sono anche le 3 fasi della timeline di tracciabilità: un solo modello mentale in tutto il sito.
- **Persone** è fiducia, non navigazione: la parte certificazioni IPC va in *Qualità* (dove la cerca il responsabile qualità), la parte cultura/turnover va in *Chi siamo*.
- **Progetti finanziati** ha valore istituzionale (obbligo di pubblicità PR FESR) ma non commerciale → sezione di *Chi siamo*, linkata anche dal footer.
- **Contatti e Consulenza** avevano due form diversi per lo stesso scopo → un solo form breve, con i recapiti a fianco.
- **Tracciabilità** resta di primo livello: è il differenziale più forte di EES ("Tracciare è meglio di promettere") e il responsabile qualità la cerca per nome.

## 4. Wireframe testuale della home

```
┌──────────────────────────────────────────────────────────────────────┐
│ [logo]                                  [Richiedi un preventivo] [Menu ≡] │  header sticky
├──────────────────────────────────────────────────────────────────────┤
│ HERO (navy, scena 3D PCB sullo sfondo a destra, griglia sottile)       │
│  PCBA ad alta affidabilità · Genova, dal 1987          (eyebrow)       │
│  Il massimo grado di affidabilità                       (H1, grande)   │
│  per ogni serie, e ogni progetto.                                      │
│  Dal 1987 siamo il partner tecnico per progetti dove il margine        │
│  di errore è zero.                                      (1 frase)      │
│  [Richiedi un preventivo]   Scarica il certificato EN 9100 (PDF) ↓     │
│  ─────────────────────────────────────────────────────────────────    │
│  EN 9100 · ISO 9001 · IPC-A-610 Classe 3 · 200+ clienti · dal 1987     │  fiducia above the fold
├──────────────────────────────────────────────────────────────────────┤
│ LOGHI CLIENTI  "Ci scelgono" CERN · Leonardo · INFN · IIT · ...         │  fiducia, scroll 1
├──────────────────────────────────────────────────────────────────────┤
│ SETTORI  "Uno standard per tutti i settori. Il più alto che esiste."   │  percorso 1
│  [Aerospazio e difesa] [Ferroviario] [Biomedicale]                     │
│  [Automotive] [Industriale] [Ricerca e innovazione]   card con foto    │
├──────────────────────────────────────────────────────────────────────┤
│ SERVIZI  "Non promettiamo affidabilità. La incorporiamo nel processo." │
│  (01) Sviluppo e prototipazione ──● (02) Produzione ──● (03) Test     │  traccia SVG che si disegna
├──────────────────────────────────────────────────────────────────────┤
│ NUMERI  200+ clienti · 2.000 commesse/anno · 280.000+ comp/h · 100% AOI│  contatori
├──────────────────────────────────────────────────────────────────────┤
│ QUALITÀ  badge certificazioni + "Scarica" per ognuno                   │  percorso 2
├──────────────────────────────────────────────────────────────────────┤
│ TRACCIABILITÀ  timeline animata: Sviluppo → Produzione → Test → MDP     │
├──────────────────────────────────────────────────────────────────────┤
│ PER CHI  Big project & company │ Start-up                              │  segmentazione
├──────────────────────────────────────────────────────────────────────┤
│ CONTATTO  "Parliamo del tuo progetto"  form breve  │  tel / email      │  percorso 3
├──────────────────────────────────────────────────────────────────────┤
│ FOOTER  recapiti · sedi · documenti legali · P.IVA                     │
└──────────────────────────────────────────────────────────────────────┘
```

Un messaggio e un'azione per schermata: ogni sezione ha un titolo, una frase e al massimo un link; l'unica azione "piena" (bottone pieno blu) è sempre "Richiedi un preventivo".

## 5. Template delle pagine interne

- **Hero di pagina** (navy): eyebrow, H1, una frase, CTA primaria + secondaria opzionale.
- **Contenuto** in blocchi Gutenberg con stili del tema; i dettagli tecnici stanno in blocchi espandibili (`core/details`), così la pagina resta scansionabile.
- **Fascia CTA finale** uguale ovunque ("Parliamo del tuo progetto" → Contatti).
- **Settore**: problema (criticità) → approccio EES → servizi rilevanti → capacità tecniche (espandibile) → FAQ (espandibili) → CTA.

## 6. Piano del tema

| Area | Scelta | Perché |
|---|---|---|
| Tipo | Tema classico PHP (`front-page`, `page`, `single`, `archive`, `index`, `404`, `search`) | Richiesto; compatibile con l'editor a blocchi per il contenuto. |
| Contenuti editabili | **Customizer** (hero, numeri, recapiti, CTA secondaria, logo per sfondi scuri) + **CPT** *Clienti* e *Certificazioni* | Nessuna dipendenza da plugin a pagamento (ACF): loghi e certificati si gestiscono come post con immagine in evidenza e PDF. |
| Componenti nel contenuto | Shortcode `[ees_form]`, `[ees_timeline]`, `[ees_certifications]`, `[ees_clients]`, `[ees_sectors]`, `[ees_stats]`, `[ees_cta]` | Riutilizzabili in qualunque pagina dall'editor. |
| Menu | `wp_nav_menu` + `EES_Circuit_Walker` → nodi e tracce SVG, sottovoci a ventaglio | Editabile da Aspetto › Menu, markup `<nav>/<button>/<a>` accessibile. |
| JS | Vite, 2 entry: `main` (menu, header, GSAP/ScrollTrigger, form) e `hero` (solo home). Three.js importato dinamicamente **solo** se WebGL c'è e il device non è debole | LCP non dipende dal 3D; niente CDN. |
| Font | Onest 400/500/600/700 self-hosted (woff2 latin + latin-ext), preload del 400 e 700 | LCP e CLS. |
| Form | Handler PHP proprio: nonce, honeypot, time-trap, rate limit, validazione MIME/dimensione dell'allegato, salvataggio come CPT privato *Richieste* + `wp_mail` | Nessuna richiesta persa se la mail fallisce; funziona anche senza JS. |
| Accessibilità | Contrasto AA, focus visibile azzurro, target ≥ 44 px, skip link, focus trap nel menu, `prefers-reduced-motion` → solo dissolvenze | Requisiti del brief. |
| SEO | `title-tag`, meta description (excerpt), Open Graph, JSON-LD `Organization` | Nessun plugin SEO obbligatorio; si disattiva automaticamente se è attivo Yoast/Rank Math. |
| Import | Pulsante "Importa contenuti EES" (Aspetto › EES) e `wp ees import` | Crea pagine, menu, clienti e certificazioni dai testi estratti dal sito. |
