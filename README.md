# Samuele — action roguelike fantasy (titolo provvisorio)

Action roguelike 2D top-down in pixel art per Android, realizzato con **Godot 4.8** (GDScript tipizzato, renderer *Compatibility*).
La visione completa e la roadmap sono in [`SPEC.md`](SPEC.md).

**Stato: Milestone 3, la meta-progressione.** Il gioco si apre nel *Rifugio della Fiamma*. Lì si spendono le **Braci** guadagnate nelle run per i potenziamenti permanenti dell'Altare e si sceglie (o si sblocca) la classe alla Rastrelliera: **Guerriero** (fendente e combo), **Mago** (dardo arcano e Esplosione arcana) o **Ranger** (freccia e Raffica). Dal Varco si entra nelle *Cripte di Vel-Anor*: un piano di 8 livelli generato dal seed, con Benedizioni, 5 tipi di nemici e il boss Morvath. I progressi sono salvati su disco e una run interrotta (anche se Android chiude l'app) si riprende dal Varco. Il design è descritto in [`docs/M2.md`](docs/M2.md) e [`docs/M3.md`](docs/M3.md).

## Aprire e avviare

1. Installa Godot 4.8 (o una 4.x più recente) da <https://godotengine.org/download>.
2. In Godot scegli **Importa** e seleziona `project.godot`.
3. Premi **F5**: parte il Rifugio (`hub/Hub.tscn`). Per provare subito una stanza apri `rooms/Room.tscn` e premi **F6**.

In alto a destra, sotto il pulsante di pausa, c'è un contatore FPS per verificare i 60 fps sul telefono. Si disattiva con `show_fps` nel nodo HUD.

### Comandi

| Azione | Tastiera | Touch |
|---|---|---|
| Movimento | WASD / frecce | Joystick dinamico nella metà sinistra |
| Attacco base (combo del Guerriero, colpo a distanza di Mago e Ranger) | J | Pulsante **Attacco** |
| Schivata | K / Spazio | Pulsante **Schiva** |
| Abilità speciale | L | Pulsante **Speciale** (con il cooldown radiale) |
| Pausa | Esc / P | Pulsante **II** in alto a destra |

Su desktop i controlli touch sono nascosti. Per provarli con il mouse imposta `force_visible = true` in `data/ui/touch_config.tres`.

## Struttura

```
core/          autoload (Game, RNG, SaveManager, Meta, Run, Pools, Audio), generatore del piano, classi Resource dei dati
components/    HealthComponent, Hitbox, Hurtbox, KnockbackComponent, LpcCharacterSprite, Shadow
entities/      player/, enemies/ (EnemyBase + 5 nemici), boss/ (Morvath), projectiles/ (MagicBolt, EnemyProjectile)
data/          tutti i valori di gameplay in .tres: player/, classes/, meta_upgrades/, meta_catalog.tres, hub/,
               enemies/, boss/, projectiles/, rooms/ (piante ASCII), encounters/, upgrades/, floors/, feel/, ui/,
               lpc_layouts/, audio/
fx/            hit-stop/shake (camera), shader del flash, scintille, numeri del danno, effetto di spawn
hub/           Hub.tscn (Rifugio), postazioni (Altare, Rastrelliera), pannelli di negozio, classi e Varco
rooms/         Room.tscn, mappa a tile dalla pianta ASCII, ondate, props/ (porte, ricompense, falò)
ui/            HUD (con barra del boss), TouchControls, PauseMenu (con Crediti), scelta della Benedizione, fine run
tools/         builder di SpriteFrames dal layout LPC, generatore dei placeholder
tests/         test automatici e cattura di screenshot
assets/        sprites/ e tiles/ (vuote finché non arrivano i PNG LPC)
```

### Dove si regolano i valori

Nel codice non ci sono valori di gameplay scritti a mano: si modificano tutti dall'Inspector.

- `data/classes/*.tres`: le classi (nome, descrizione, statistiche, aspetto, costo di sblocco in Braci). Le statistiche sono in `data/player/samuele_stats.tres` (Guerriero), `mage_stats.tres` e `ranger_stats.tres`: HP, velocità, attacco base (`primary_mode` fendente o colpo, animazione, velocità, quantità e aspetto dei proiettili), combo, schivata, abilità speciale, input buffer. L'aspetto dei proiettili è in `data/player/*_look.tres`.
- `data/meta_catalog.tres`: elenco di classi e potenziamenti permanenti. Ogni potenziamento (`data/meta_upgrades/*.tres`) ha i costi per livello e i modificatori applicati a ogni livello.
- `data/hub/rifugio.tres`: pianta del Rifugio (`F` fuoco, `S` Altare e Rastrelliera da sinistra, `D` Varco).
- `data/enemies/*.tres`: Braci lasciate, HP, velocità, ingaggio, comportamento (mischia o a distanza), preavviso, affondo o proiettile. Zombie, spettro e negromante sono definiti solo con i dati.
- `data/boss/morvath.tres`: vita, fendente, evocazione, anello di schegge, soglia e velocità della fase 2.
- `data/floors/crypts.tres`: profondità del piano, nodi per livello, probabilità del tesoro, piante, incontri, pool di Benedizioni, pesi delle ricompense, Braci per stanza e per il boss.
- `data/floors/crypts_tiles.tres`: grafica del bioma (pavimenti con il loro peso, facciate e sommità dei muri, colonne, porte, decorazioni). Le PNG da 32×32 sono in `assets/tiles/crypt/` e si rigenerano con `tools/tiles/prepare_tiles.py`.
- `data/rooms/*.tres`: piante ASCII (`#` muro, `.` pavimento, `O` colonna, `P` partenza, `S` spawn, `D` porta, `F` ricompensa/falò/boss). Per creare una stanza nuova si aggiunge un `.tres` e lo si inserisce nella lista `templates` del piano.
- `data/encounters/*.tres`: ondate, profondità minima e massima, peso.
- `data/upgrades/*.tres`: Benedizioni come elenco di modificatori (`stat`, `multiply`, `add`) di `PlayerStats`; `classes` le limita ad alcune classi.
- `data/feel/feel_config.tres`: hit-stop, screen shake, flash, knockback, particelle, numeri del danno (attivabili e disattivabili).
- `data/ui/touch_config.tres`: raggio del joystick (60 px), zona morta (15%), dimensioni e posizioni dei pulsanti.
- `data/audio/sfx_library.tres`: associa i suoni (`swing`, `hit`, `dodge`, `cast`, `player_hurt`, `enemy_death`, …) ai file audio. Per ora è vuoto; i punti in cui il codice richiama i suoni ci sono già.

## Sprite LPC

Gli spritesheet in `assets/sprites/` sono composti con i livelli dello *Universal LPC Spritesheet Character Generator*: le ricette sono in `tools/lpc/*.json` (Samuele nelle 3 classi: `samuele.json`, `samuele_mage.json`, `samuele_ranger.json`; nemici e boss), `tools/lpc/download_lpc.sh` scarica i livelli e `tools/lpc/compose_lpc.py` li compone. Si possono anche sostituire con PNG esportati direttamente dal generatore.

Il gioco li usa da solo al posto dei placeholder, senza modifiche al codice. Il layout atteso (frame 64×64, 13 colonne, righe su/sinistra/giù/destra) è descritto in `data/lpc_layouts/lpc_standard.tres`. Se il generatore esporta righe in più (idle, run…), basta aggiornare quel file. All'avvio viene controllata la dimensione del PNG: se non corrisponde al layout compare un avviso e si torna al placeholder.

Aggiungi gli autori degli asset a `CREDITS.txt`, che viene mostrato dalla schermata Crediti nel menu di pausa (lo richiedono le licenze CC-BY-SA/GPL).

## Test automatici

```bash
godot --headless --path . res://tests/TestRunner.tscn        # codice di uscita 0 = tutto ok
xvfb-run godot --path . --resolution 1280x720 res://tests/Capture.tscn -- /percorso/screenshot
```

I test di M1 controllano l'Input Map, il layout LPC, il movimento, l'attacco e la combo, hit-stop/flash/shake/knockback, l'invulnerabilità della schivata, il preavviso dello scheletro e la possibilità di schivarlo, la magia e il suo cooldown, il multitouch.

I test di M2 controllano:
- che il piano sia deterministico a parità di seed e strutturalmente valido su 59 seed;
- che tutte le piante ASCII siano valide;
- le Benedizioni;
- il flusso stanza → ricompensa → scelta → porte → stanza successiva, con HP e Benedizioni mantenuti;
- l'arciere a distanza e i nemici definiti solo con i dati;
- il boss (preavvisi, fase 2, anello, evocazione, vittoria);
- la morte seguita da una nuova run con un seed diverso.

I test di M3 controllano:
- i salvataggi su disco (MetaState e RunState identici dopo la rilettura, seed a 64 bit, versione, file corrotti messi da parte);
- il negozio, gli sblocchi e i potenziamenti permanenti applicati alla run;
- le Braci raccolte, mostrate nell'HUD e depositate a fine run;
- le 3 classi (sprite, attacco base a distanza che colpisce, abilità speciale, Benedizioni filtrate per classe);
- la ripresa della run (stessa stanza, HP, Benedizioni e Braci; una stanza già superata non ridà la ricompensa);
- il Rifugio (pannelli, acquisto, sblocco del Mago, partenza, ritorno con la run in sospeso, abbandono).

I salvataggi veri sono `user://meta.json` e `user://run.json`. I test usano file separati e non li toccano.

## Export Android (APK di debug)

Il preset **Android** è già in `export_presets.cfg` (landscape, arm64-v8a e armeabi-v7a, schermo intero immersivo).

1. **Export template**: in Godot apri *Editor → Gestisci modelli di esportazione → Scarica e installa*. In alternativa scarica `Godot_v4.8-stable_export_templates.tpz` dalla pagina delle release e installalo dallo stesso menu.
2. **JDK 17**: installa OpenJDK 17 (ad esempio da <https://adoptium.net>).
3. **Android SDK**: installa Android Studio, oppure solo i *command line tools*, e da `sdkmanager` installa `platform-tools`, `cmdline-tools;latest` e le versioni di `build-tools` e `platforms` richieste da Godot (per Godot 4.8: `build-tools;36.1.0` e `platforms;android-36`; se ne manca una, l'export lo segnala).
4. In Godot apri *Editor → Impostazioni dell'editor → Export → Android* e imposta **Java SDK Path** (la cartella del JDK) e **Android SDK Path** (la cartella dell'SDK).
5. **Keystore di debug**: di solito Godot lo crea da solo. Se manca:
   ```bash
   keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
     -keystore debug.keystore -storepass android \
     -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
   ```
   Poi indicalo in *Impostazioni dell'editor → Export → Android → Debug Keystore* (utente `androiddebugkey`, password `android`).
6. Apri *Progetto → Esporta… → Android → Esporta progetto*, lascia attiva l'opzione "Export With Debug" e salva `build/samuele-debug.apk`.
7. Sul telefono attiva *Opzioni sviluppatore → Debug USB*, collegalo e installa:
   ```bash
   adb install -r build/samuele-debug.apk
   ```
   Con il telefono collegato puoi anche usare l'icona Android in alto a destra nell'editor (*Remote Debug / One-click deploy*).

## Licenze

Codice del progetto: dell'autore. I futuri asset LPC sono CC-BY-SA 3.0 / GPL 3.0: vedi `CREDITS.txt`.
