# SPEC — Gioco fantasy per Samuele (titolo provvisorio)

Action roguelike 2D top-down in pixel art per Android. Il protagonista è **Samuele**. Tono fantasy epico e serio (ispirazione: Il Signore degli Anelli), mondo e nomi originali.

Questo documento ha due parti:
- **Parte A — Visione e architettura**: vale per tutto il progetto e va rispettata da subito.
- **Parte B — Milestone 1 (prototipo di combattimento)**: è l'unica cosa da implementare adesso.

---

## PARTE A — Visione e architettura

### A1. Requisito di durata: almeno 80 ore
80 ore di contenuto lineare fatto a mano non sono realistiche. La durata si ottiene con la **rigiocabilità sistemica**, come in Hades o Dead Cells:

| Leva | Come contribuisce |
|---|---|
| Run brevi (20–30 min) | Sessioni adatte al telefono, molte run nel tempo |
| Build variabili | Classi, armi, incantesimi e reliquie casuali → ogni run è diversa |
| Meta-progressione | Valuta persistente, potenziamenti permanenti, sblocchi |
| Storia a rilascio progressivo | Dialoghi e lore che avanzano run dopo run; più finali |
| Livelli di difficoltà | Dopo la prima vittoria si sbloccano "Sigilli" (difficoltà 1–20) |
| Collezioni | Bestiario, codex della lore, obiettivi |

Curva di durata obiettivo (giocatore abile):
- prima vittoria: ~10 ore (15–25 run)
- storia completa e finale vero: ~40 ore
- tutti i Sigilli e le collezioni: 80+ ore

Contenuto finale previsto (indicativo, da raggiungere per milestone):
- 5 biomi × 3 piani + boss di bioma; boss finale
- 3 classi giocabili (Guerriero, Mago, Ranger), 3+ armi per classe
- 25–30 tipi di nemici (più varianti élite)
- 80–100 reliquie/incantesimi con sinergie
- hub (accampamento/villaggio) con PNG, negozio di potenziamenti permanenti, codex

### A2. Principi architetturali (obbligatori da subito)
1. **Contenuti data-driven**: armi, nemici, reliquie, incantesimi, stanze e dialoghi sono `Resource` di Godot (`.tres`) o file di dati, **mai cablati nel codice**. Aggiungere un nemico o una reliquia non deve richiedere nuovo codice se usa comportamenti esistenti.
2. **Separazione dello stato**:
   - `RunState`: stato della run corrente (HP, build, piano, seed) — si azzera a fine run.
   - `MetaState`: progressione permanente (valuta, sblocchi, storia, statistiche).
3. **Salvataggio robusto per mobile**: Android può chiudere l'app in qualsiasi momento. Salvare `MetaState` a ogni cambiamento e `RunState` all'ingresso di ogni stanza e su `NOTIFICATION_APPLICATION_PAUSED` / `NOTIFICATION_WM_CLOSE_REQUEST`. Salvataggi versionati (campo `save_version`) per poter migrare in futuro.
4. **RNG con seed**: un unico generatore per la run, con seed salvato, per riprodurre i bug e permettere run giornaliere.
5. **Componenti riutilizzabili**: `HealthComponent`, `Hitbox`, `Hurtbox`, `KnockbackComponent`, ecc. condivisi tra giocatore e nemici.
6. **Prestazioni**: 60 fps stabili su un telefono Android di fascia media; object pooling per proiettili ed effetti.

### A3. Stack e impostazioni
- **Godot 4.x** (ultima versione stabile), **GDScript con tipizzazione statica**.
- Rendering: `Compatibility` (massima compatibilità Android).
- Risoluzione base **640×360**, orientamento **landscape**, stretch mode `canvas_items`, aspect `expand`.
- Pixel art: filtro texture `Nearest` a livello di progetto; niente sfocature.
- Controllo versione: git dal primo commit.

### A4. Grafica: sprite LPC
- Personaggi generati con lo **Universal LPC Spritesheet Character Generator** (PNG forniti dal committente). Samuele ha uno sprite personalizzato; i nemici umanoidi (es. scheletri) usano lo stesso generatore.
- Ambienti dal set LPC di OpenGameArt (tile 32×32).
- Layout standard dello spritesheet LPC: frame 64×64, 13 colonne. Righe (direzioni nell'ordine **su, sinistra, giù, destra**):
  - 0–3 spellcast (7 frame)
  - 4–7 thrust (8 frame)
  - 8–11 walk (9 frame; il frame 0 è la posa ferma)
  - 12–15 slash (6 frame)
  - 16–19 shoot (13 frame)
  - 20 hurt (6 frame, una sola direzione)
- Le versioni recenti del generatore possono esportare righe aggiuntive (idle, run, ecc.). **Rendere il layout configurabile** tramite una `Resource` `LpcLayout` (riga, numero di frame e fps per ogni animazione) e verificare le dimensioni del PNG all'import.
- Licenza CC-BY-SA / GPL: prevedere una schermata **Crediti** che legge l'elenco degli autori da un file di testo.

### A5. Roadmap delle milestone
1. **M1 — Prototipo di combattimento** (Parte B).
2. **M2 — Loop della run**: piano generato come grafo di stanze da template, 4–5 nemici, ricompense tra le stanze, boss del bioma 1, morte → schermata di fine run.
3. **M3 — Meta-progressione**: hub, valuta persistente, potenziamenti permanenti, sistema di salvataggio completo, selezione classe (3 classi).
4. **M4 — Contenuti**: biomi 2–5, pool di reliquie e sinergie, boss.
5. **M5 — Narrativa**: dialoghi progressivi nell'hub, codex della lore sbloccabile, finali multipli.
6. **M6 — Endgame**: Sigilli di difficoltà, bestiario, obiettivi, bilanciamento.
7. **M7 — Rifinitura**: audio, UI, ottimizzazione e test su dispositivi reali.

Una milestone si chiude solo quando i criteri di accettazione sono soddisfatti e il gioco gira su un telefono vero.

---

## PARTE B — Milestone 1: prototipo di combattimento

### B1. Obiettivo
Una stanza chiusa in cui Samuele combatte ondate di scheletri, con controlli touch. **Lo scopo è il feeling del combattimento**: deve essere divertente per 5 minuti di fila prima di passare a M2.

### B2. Struttura del progetto
```
res://
  core/            # autoload: Game, RNG, SaveManager (stub per ora)
  components/      # HealthComponent, Hitbox, Hurtbox, Knockback
  entities/
    player/        # Player.tscn, player.gd, stati
    enemies/       # Skeleton.tscn, enemy_base.gd
    projectiles/   # MagicBolt.tscn
  data/
    lpc_layouts/   # LpcLayout .tres
    enemies/       # EnemyData .tres (HP, velocità, danni...)
    player/        # PlayerStats .tres
  ui/              # HUD.tscn, TouchControls.tscn, GameOver.tscn
  rooms/           # Room.tscn (stanza di test)
  fx/              # hit spark, numeri danno, screen shake
  assets/
    sprites/       # samuele.png, skeleton.png (forniti dal committente)
    tiles/
  tools/           # script di utilità (es. builder SpriteFrames da LPC)
```

### B3. Controlli
**Touch (multitouch obbligatorio):**
- **Joystick virtuale dinamico** nella metà sinistra dello schermo: compare dove si appoggia il dito, raggio ~60 px, zona morta 15%. Implementato da zero, senza addon.
- Pulsanti a destra: **Attacco** (grande), **Schivata**, **Magia** (con indicatore di cooldown radiale).
- Deve essere possibile muoversi e premere i pulsanti contemporaneamente.

**Tastiera (per sviluppo su desktop):** WASD per muoversi, J attacco, K schivata, L magia, Esc pausa.

Tutto passa dall'Input Map (`move_left/right/up/down`, `attack`, `dodge`, `cast`), così touch e tastiera producono le stesse azioni.

### B4. Giocatore (Samuele)
Macchina a stati: `IDLE`, `MOVE`, `ATTACK`, `DODGE`, `CAST`, `HURT`, `DEAD`.
Direzione a 4 vie, presa dall'ultimo input di movimento non nullo.

Valori iniziali (in `PlayerStats.tres`, da bilanciare):

| Parametro | Valore |
|---|---|
| HP | 6 (mostrati come 3 cuori, a mezzi cuori) |
| Velocità | 110 px/s, con accelerazione e decelerazione brevi (non scivolare) |
| Attacco (slash) | danno 1, animazione ~0,35 s, hitbox ad arco davanti al personaggio attiva solo nei frame centrali; combo di 2 colpi se si ripreme durante la finestra finale |
| Schivata | 0,25 s a 280 px/s nella direzione del joystick, invulnerabile per tutta la durata, cooldown 0,6 s |
| Magia | proiettile (MagicBolt) a 220 px/s, danno 2, cooldown 1,5 s, animazione spellcast |
| Invulnerabilità dopo un colpo | 0,8 s con lampeggio dello sprite |

Input buffering: un attacco o una schivata premuti fino a 0,1 s prima della fine dell'azione corrente vengono eseguiti appena possibile.

### B5. Nemico: Scheletro
Dati in `EnemyData.tres`.

| Parametro | Valore |
|---|---|
| HP | 3 |
| Velocità | 60 px/s |
| Raggio di ingaggio | 200 px |
| Attacco | a 40 px dal giocatore: **preavviso di 0,4 s** (sprite che lampeggia di rosso + piccolo arretramento), poi affondo breve; danno 1 |
| Danno da contatto | 1 |

Comportamento: vaga quando è lontano, insegue quando il giocatore entra nel raggio, attacca a distanza ravvicinata. Se colpito subisce un breve stordimento e un knockback. Alla morte: animazione hurt, dissolvenza, rimozione.

### B6. Stanza e flusso
- Stanza chiusa circa 2×2 schermi, con pavimento a tile, muri con collisioni e qualche ostacolo (colonne).
- Camera che segue il giocatore con lieve smoothing, limitata ai bordi della stanza.
- 3 ondate (3, 5, 7 scheletri) che compaiono con un effetto di spawn ai bordi.
- Fine delle 3 ondate → schermata "Stanza completata" con pulsante Ricomincia.
- HP a 0 → schermata Game Over con pulsante Ricomincia.
- Pausa con pulsante touch in alto a destra (ed Esc).

### B7. Game feel (priorità alta, non opzionale)
- **Hit-stop**: 50–70 ms a ogni colpo andato a segno.
- **Screen shake** leggero sui colpi, più forte quando Samuele subisce danno.
- **Flash bianco** del nemico colpito (shader semplice).
- **Knockback** su nemici e giocatore.
- Particelle o scintilla all'impatto; numeri del danno opzionali (attivabili da una costante).
- Hook audio: `AudioStreamPlayer` per colpo, schivata, magia, danno subito e morte. Per ora si possono lasciare senza file, ma i punti di chiamata devono esserci.
- Tutti i parametri di feeling (durate, intensità) devono essere esposti come costanti o in una `Resource` per poterli regolare velocemente.

### B8. HUD
- Cuori in alto a sinistra.
- Numero dell'ondata in alto al centro.
- Cooldown della magia sul relativo pulsante.
- UI scalata per essere leggibile su un telefono da 6".

### B9. Export Android
- Preset di export Android: landscape, APK di debug.
- Nel README, la procedura per: installare gli export template, configurare l'Android SDK/JDK in Godot, il keystore di debug e l'installazione via `adb install`.

### B10. Criteri di accettazione M1
- [ ] Il progetto si apre in Godot 4.x senza errori né warning di tipizzazione.
- [ ] Su desktop funziona tutto da tastiera.
- [ ] Su un telefono Android l'APK si installa, gira a 60 fps e i controlli touch funzionano in multitouch.
- [ ] Le animazioni LPC sono corrette in tutte e 4 le direzioni (camminata, slash, spellcast, hurt).
- [ ] Schivata con invulnerabilità verificabile (si passa attraverso un attacco senza danno).
- [ ] Il preavviso dello scheletro è leggibile: un giocatore attento può sempre schivare.
- [ ] Hit-stop, shake, flash e knockback presenti e regolabili.
- [ ] 3 ondate → vittoria; morte → game over; entrambe riavviano la stanza.
- [ ] Nessun valore di gameplay cablato negli script: sono tutti in `.tres` o costanti centralizzate.

### B11. Fuori ambito per M1
Generazione procedurale, ricompense, reliquie, hub, salvataggi reali (solo lo stub di `SaveManager`), storia e dialoghi, menu principale, audio definitivo.

### B12. Istruzioni operative per l'agente
- Lavorare per piccoli step con un commit git per ciascuno (es. scheletro del progetto → player e movimento → animazioni LPC → attacco → nemico → ondate → game feel → touch → export).
- Se gli sprite non sono ancora in `assets/sprites/`, usare placeholder generati (rettangoli colorati 32×48 con una freccia di direzione) dietro la stessa interfaccia, così sostituirli non richiede di cambiare il codice.
- Non scaricare asset da internet e non inventarne di finti "definitivi".
- Prima di dichiarare chiusa la milestone, rileggere i criteri della sezione B10 e indicare quali sono verificati e quali richiedono un test su un dispositivo reale.
