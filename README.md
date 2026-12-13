# Samuele — action roguelike fantasy (titolo provvisorio)

Action roguelike 2D top-down in pixel art per Android, realizzato con **Godot 4.8** (GDScript tipizzato, renderer *Compatibility*).
La visione completa e la roadmap sono in [`SPEC.md`](SPEC.md).

**Stato: Milestone 1, il prototipo di combattimento.** È una stanza chiusa in cui Samuele affronta 3 ondate di scheletri, con controlli touch e da tastiera.

## Aprire e avviare

1. Installa Godot 4.8 (o una 4.x più recente) da <https://godotengine.org/download>.
2. In Godot scegli **Importa** e seleziona `project.godot`.
3. Premi **F5**: parte `rooms/Room.tscn`.

In alto a destra, sotto il pulsante di pausa, c'è un contatore FPS per verificare i 60 fps sul telefono. Si disattiva con `show_fps` nel nodo HUD.

### Comandi

| Azione | Tastiera | Touch |
|---|---|---|
| Movimento | WASD / frecce | Joystick dinamico nella metà sinistra |
| Attacco (combo a 2 colpi) | J | Pulsante **Attacco** |
| Schivata | K / Spazio | Pulsante **Schiva** |
| Magia | L | Pulsante **Magia** (con il cooldown radiale) |
| Pausa | Esc / P | Pulsante **II** in alto a destra |

Su desktop i controlli touch sono nascosti. Per provarli con il mouse imposta `force_visible = true` in `data/ui/touch_config.tres`.

## Struttura

```
core/          autoload (Game, RNG, SaveManager stub, Pools, Audio) e classi Resource dei dati
components/    HealthComponent, Hitbox, Hurtbox, KnockbackComponent, LpcCharacterSprite, Shadow
entities/      player/, enemies/ (EnemyBase + Skeleton), projectiles/ (MagicBolt)
data/          tutti i valori di gameplay in .tres: player/, enemies/, feel/, rooms/, ui/, lpc_layouts/, audio/
fx/            hit-stop/shake (camera), shader del flash, scintille, numeri del danno, effetto di spawn
rooms/         Room.tscn, costruzione della mappa a tile, gestione delle ondate
ui/            HUD, TouchControls, PauseMenu (con Crediti), GameOver (vittoria/sconfitta)
tools/         builder di SpriteFrames dal layout LPC, generatore dei placeholder
tests/         test automatici e cattura di screenshot
assets/        sprites/ e tiles/ (vuote finché non arrivano i PNG LPC)
```

### Dove si regolano i valori

Nel codice non ci sono valori di gameplay scritti a mano: si modificano tutti dall'Inspector.

- `data/player/samuele_stats.tres`: HP, velocità, attacco, combo, schivata, magia, input buffer.
- `data/enemies/skeleton.tres`: HP, velocità, raggio di ingaggio, preavviso, affondo, stordimento.
- `data/feel/feel_config.tres`: hit-stop, screen shake, flash, knockback, particelle, numeri del danno (attivabili e disattivabili).
- `data/rooms/test_room.tres` e `test_room_waves.tres`: dimensioni della stanza, colonne, ondate (3, 5, 7).
- `data/ui/touch_config.tres`: raggio del joystick (60 px), zona morta (15%), dimensioni e posizioni dei pulsanti.
- `data/audio/sfx_library.tres`: associa i suoni (`swing`, `hit`, `dodge`, `cast`, `player_hurt`, `enemy_death`, …) ai file audio. Per ora è vuoto; i punti in cui il codice richiama i suoni ci sono già.

## Sprite LPC

Metti i PNG esportati dallo *Universal LPC Spritesheet Character Generator* in:

- `assets/sprites/samuele.png`
- `assets/sprites/skeleton.png`

Il gioco li usa da solo al posto dei placeholder, senza modifiche al codice. Il layout atteso (frame 64×64, 13 colonne, righe su/sinistra/giù/destra) è descritto in `data/lpc_layouts/lpc_standard.tres`. Se il generatore esporta righe in più (idle, run…), basta aggiornare quel file. All'avvio viene controllata la dimensione del PNG: se non corrisponde al layout compare un avviso e si torna al placeholder.

Aggiungi gli autori degli asset a `CREDITS.txt`, che viene mostrato dalla schermata Crediti nel menu di pausa (lo richiedono le licenze CC-BY-SA/GPL).

## Test automatici

```bash
godot --headless --path . res://tests/TestRunner.tscn        # codice di uscita 0 = tutto ok
xvfb-run godot --path . --resolution 1280x720 res://tests/Capture.tscn -- /percorso/screenshot
```

I test controllano l'Input Map, il layout LPC (righe e frame per direzione), il movimento, l'attacco e la combo, hit-stop/flash/shake/knockback, l'invulnerabilità della schivata, il preavviso di 0,4 s dello scheletro e la possibilità di schivarlo, la magia e il suo cooldown, il multitouch (joystick più pulsante insieme, zona morta), il game over, la vittoria dopo le ondate 3/5/7 e il riavvio.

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
