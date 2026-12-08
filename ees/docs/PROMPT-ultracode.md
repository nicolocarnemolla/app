# Prompt per la sessione successiva

Copia tutto quello che segue la linea.

---

Sei un senior UX/UI designer e sviluppatore WordPress/Three.js. Lavori sul repo `nicolocarnemolla/app`, branch `claude/ees-wordpress-custom-theme-fs3hu8` (già pushato). Committa e pusha solo su quel branch. Non aprire PR.

## Contesto

In `ees/` c'è un tema WordPress classico per **EES – Electronic Engineering Service**: Genova, dal 1987, PCBA ad alta affidabilità per aerospazio, difesa, biomedicale, ferroviario, automotive e industriale.

- Leggi prima `ees/docs/UX.md`: utenti, percorsi, IA, wireframe home.
- Poi leggi il codice in `ees/ees-theme/`:
  - PHP in `inc/` e nei template
  - sorgenti in `src/`, buildati con Vite in `assets/build/`
  - hero 3D in `src/js/hero.js` e `src/js/three/pcb-scene.js`
- Il tema funziona già:
  - Customizer, CPT clienti/certificazioni/richieste, form preventivo sicuro
  - menu "mappa di circuito" con walker custom
  - importer contenuti (`wp ees import`)
  - animazioni GSAP/ScrollTrigger
  - fallback senza WebGL e reduced-motion
- Per la verifica in locale, Docker non c'è. Usa:
  - WordPress via Composer
  - MariaDB da apt
  - `php -S localhost:8080 -t site router.php`, dove `router.php` gira tutte le richieste su `index.php` se il file non esiste
  - tema collegato con symlink in `wp-content/themes/ees`

## Vincoli di brand (obbligatori)

- Colori: blu `#0364fb`, navy `#00055f`, sky `#8ac8f8`, bianco, testo `#1e1e1e`.
- Font: Onest self-hosted.
- Niente gradienti, niente emoji, niente colori caldi (quindi **niente verde solder-mask né rame arancio**). Ombre solo in tinte di blu.
- Il logo non si ricolora né si distorce.
- Contrasto AA, focus visibile, target ≥44px. Con `prefers-reduced-motion` tutto diventa dissolvenze.
- Lighthouse mobile ≥85, LCP <2.5s. Three.js si carica solo dopo load + idle.

## Problema da risolvere

La scena attuale della hero è una PCB procedurale casuale: tracce sparse, componenti senza logica. Sembra fatta male e comunica il contrario di "alta affidabilità". **Va buttata e rifatta.**

## Cosa costruire

### 1. Una scheda reale, mostrata come in un viewer ODB++

Usa un progetto open hardware con licenza permissiva:

- **Repo:** https://github.com/Hanqaqa/Easyduino. Licenza **CERN-OHL-P v2**: uso commerciale consentito, purché si mantengano le note di licenza.
- **Scheda consigliata:** cartella `STM32F103 Bluepill`, cioè LQFP48, quarzo, regolatore, USB e passivi: neutra e leggibile.
- **Alternativa:** `ESP32S3`.
- **Da evitare:** le cartelle Arduino Uno/Nano, per non mostrare un prodotto riconoscibile e marchiato.
- **Se il clone di GitHub è bloccato dalla rete,** fermati e chiedimi di caricare lo zip del repo. Non cercare host alternativi.

Pipeline consigliata, da eseguire in build e non nel browser. Lo script va in `ees-theme/tools/pcb/`:

1. **Layer.** Installa KiCad 9 (`kicad-cli`) e dal `.kicad_pcb` esporta un SVG per layer: F.Cu, B.Cu, F.SilkS, F.Mask, Edge.Cuts e le forature. Puoi esportare anche l'ODB++ (`kicad-cli pcb export odb`) e tenerlo come sorgente.
   - Alternativa: parsare i Gerber con `@tracespace/parser` / `@tracespace/plotter`.
2. **Componenti.** Dal `.kicad_pcb` (S-expression) estrai per ogni footprint: posizione, rotazione, lato, bounding box del courtyard e riferimento (U1, R3…). Salva tutto in un JSON compatto.
   - Altezze per tipo di package: LQFP circa 1.4 mm, 0603 circa 0.5 mm, quarzo, connettori.
   - Niente STEP/GLB: sarebbero troppo pesanti.
3. **Texture per il browser.** Converti gli SVG in texture WebP/PNG con `sharp`: 2048 px su desktop, 1024 px su mobile. In alternativa usa geometria vettoriale (`ShapeGeometry` da SVGLoader) se resta leggera. Budget totale della scena, gzip, compresa Three.js: **≤ 250 KB su mobile**.
4. **Note di licenza.** Copia `License.txt` e le note dell'autore in `ees-theme/assets/pcb/LICENSE-CERN-OHL-P.txt`. Aggiungi l'attribuzione nel README e nella pagina crediti/footer, e indica "modificato" con la data, come chiede la licenza.

### 2. Estetica da viewer ODB++ / CAM, nei colori del brand

- Sfondo navy, griglia in mm sottile, righello sui bordi, coordinate del cursore (X/Y in mm) in un angolo con font tabulare.
- Colori dei layer, tutti nelle tinte del brand:

  | Layer | Colore |
  |---|---|
  | Rame top | blu `#0364fb` |
  | Rame bottom | sky `#8ac8f8` al 35% |
  | Serigrafia | bianco |
  | Solder mask | navy chiaro traslucido |
  | Forature | anelli sky |
  | Contorno | linea sky |

- **Legenda layer a lato**, come in un vero viewer: `<button aria-pressed>` per ogni layer, che lo accende e lo spegne. Funziona da tastiera e con screen reader. Su mobile è compressa in un menu.
- **Camera:** vista ortografica o prospettica a FOV stretto, inclinata in modo controllato.
  - Rotazione lenta e limitata (±10°).
  - Leggero parallasse al mouse; con lo scroll la scheda si inclina.
  - Niente rotazione libera, niente "fluttuare".
- **Leggibilità:**
  - Desktop: la scheda sta interamente nella colonna destra (il contenitore della scena parte da circa il 52% della larghezza) e non passa mai sotto il titolo.
  - Mobile: scena semplificata e attenuata sotto il testo, oppure solo il fallback statico.
- **Fallback statico (senza WebGL, dispositivi deboli, reduced-motion):** lo stesso SVG del layer rame/serigrafia della scheda reale, non un disegno inventato.

### 3. In home, la scheda "si esplode" nei suoi layer

- Con lo scroll (ScrollTrigger, scrub) lo stack si separa in verticale: serigrafia → solder mask → rame top → dielettrico → rame bottom.
- Ogni layer ha un'etichetta da viewer: nome, spessore, se disponibile nello stackup del file.
- Ogni layer accompagna una sezione della home. Mappatura da proporre e motivare, per esempio:

  | Layer | Sezione |
  |---|---|
  | Rame | produzione |
  | Forature/test point | test e analisi |
  | Serigrafia/designatori | tracciabilità |

- Con reduced-motion i layer restano impilati e compaiono le etichette, con una dissolvenza.

### 4. Le pagine si aprono come un layer dello stampato

- Transizione tra pagine con le **View Transitions cross-document** (`@view-transition { navigation: auto; }` + `view-transition-name`): un layer navy, con il pattern del rame della scheda reale in blu tenue, scende sullo stack e poi si solleva scoprendo la nuova pagina.
- Durata ≤ 450 ms. Il contenuto non deve mai restare bloccato.
- Dove le View Transitions non sono supportate la navigazione resta normale. Con reduced-motion: dissolvenza semplice.
- Non deve rompere: focus, scroll restore, link con ancore (`#contatto`), download dei PDF, link esterni.
- Valuta lo stesso linguaggio per l'apertura del menu a schermo intero. Il menu attuale disegna tracce SVG: allinealo, senza peggiorarne l'accessibilità (focus trap, ESC, `aria-expanded`, `inert`).

## Cose ancora da chiudere (dal lavoro precedente)

1. Generare `assets/img/brand/og-ees.png` (1200×630, navy + logo su piastrina bianca) e `screenshot.png` del tema (1200×900).
2. `languages/ees.pot` con `wp i18n make-pot`.
3. `tools/make-zip.mjs` (escludere `node_modules`, `src`, `tools` e i file di package) → zip installabile in `ees/dist/`.
4. Screenshot Playwright a `deviceScaleFactor: 2` in `ees/docs/screenshots/`: home e menu aperto, desktop 1440 e mobile (iPhone 13). Aggiungi la sequenza dello stack esploso e la transizione di pagina. Chromium headless con `--enable-unsafe-swiftshader --use-angle=swiftshader` per WebGL.
5. Verifiche, con i risultati scritti in `ees/docs/QA.md`:
   - contrasto
   - tastiera, focus trap e toggle dei layer
   - reduced-motion
   - Lighthouse mobile con il Chromium in `/opt/pw-browsers/chromium` (`--headless --no-sandbox`)
   - invio del form: la mail fallisce in locale, ma la richiesta deve salvarsi
6. `ees/ees-theme/README.md`: installazione, build Vite, contenuti da Customizer/CPT/menu, shortcode, importer, sicurezza del form (`.htaccess` degli upload, nota per nginx), pipeline PCB e licenza della scheda.
7. `ees/docs/CONTENUTI.md`: cosa è estratto da ees.it e cosa è segnaposto (`[DA COMPLETARE]` / `[DA VERIFICARE]`).
8. Commit e push sul branch.

## Consegna finale

- Elenco di cosa è placeholder, cosa è estratto e quali scelte UX vanno validate con utenti reali.
- Le scelte principali motivate in breve.
- **Lo zip installabile del tema va consegnato a me**:
  - genera `ees-theme.zip` (installabile da Bacheca → Aspetto → Temi → Aggiungi → Carica tema);
  - verificalo installandolo da zero in un WordPress pulito;
  - **mandamelo come file in chat**;
  - committalo anche in `ees/release/ees-theme.zip`, così posso scaricarlo da GitHub (`ees/dist/` è in `.gitignore`).
- Manda anche gli screenshot.
