<?php
/**
 * Contenuti estratti da https://ees.it (dicembre 2026) e riorganizzati
 * secondo l'architettura proposta in docs/UX.md.
 *
 * Regola: nessun dato inventato. Dove il sito è incoerente o manca
 * un'informazione il testo riporta [DA COMPLETARE] / [DA VERIFICARE].
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * Pagine: slug => dati. L'ordine conta (i genitori prima dei figli).
 */
function ees_demo_pages() {
	$cert = 'https://ees.it/wp-content/uploads/2026/05/';

	$pages = array();

	$pages['home'] = array(
		'title'   => 'Home',
		'excerpt' => 'Dal 1987 il partner tecnico Hi-Rel per progetti PCBA mission critical. Aerospazio, difesa, biomedicale, ferroviario: sfide che conosciamo.',
		'content' => '',
		'order'   => 0,
	);

	/* ---------------------------------------------------------------- Servizi */
	$pages['servizi'] = array(
		'title'   => 'Servizi',
		'heading' => 'Soltanto l’eccellenza, al servizio dei vostri progetti.',
		'eyebrow' => 'Servizi e processo',
		'excerpt' => 'Un solo interlocutore per l’intero ciclo: progettazione, approvvigionamento, produzione, ispezione, collaudo e consegna.',
		'order'   => 1,
		'content' =>
			ees_b_p( 'Non tutti i progetti richiedono lo stesso punto di ingresso. EES può entrare quando l’idea è ancora grezza e la documentazione incompleta, oppure prendere in carico un progetto già definito e portarlo fino alla consegna.', 'ees-lead' )
			. ees_b_p( '<strong>Cambia da dove si inizia. Non cambia il metodo, il livello di controllo, la qualità della manifattura.</strong>' )
			. ees_b_sc( '[ees_services]' )
			. ees_b_group(
				ees_b_h( 'Un solo interlocutore. Per l’intero ciclo.' )
				. ees_b_p( 'Il cliente sceglie le regole di ingaggio. EES costruisce attorno a quella scelta un flusso controllato che copre progettazione, approvvigionamento, produzione, ispezione, collaudo e consegna.' )
				. ees_b_p( 'Un solo interlocutore che garantisce <strong>privacy e continuità di know-how</strong>.' ),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Il lavoro non finisce con la consegna.' )
				. ees_b_p( 'Analisi dei rientri, rilavorazioni, gestione componenti, stoccaggio e spedizioni sono presidiati con lo stesso metodo applicato alla produzione. Ogni intervento è tracciato e documentato.' )
				. ees_b_details(
					'Riparazioni e RMA',
					ees_b_p( 'Quando una scheda rientra dal campo, il problema va trovato e risolto con lo stesso metodo con cui è stata prodotta. Un team dedicato gestisce analisi e riparazione di PCBA e dispositivi elettromeccanici.' )
					. ees_b_list(
						array(
							'Processo RMA strutturato: ricezione, identificazione del guasto, analisi delle cause radice, intervento e restituzione documentata',
							'Rilavorazioni eseguite da operatori certificati IPC-A-610 e IPC J-STD-001, criteri IPC Classe 3',
							'BGA reballing interno, con stazioni dedicate e processi qualificati',
						)
					)
				)
				. ees_b_details(
					'Obsolescenza e gestione dei componenti',
					ees_b_p( 'I componenti elettronici hanno cicli di vita che raramente coincidono con quelli dei sistemi in cui vengono impiegati. EES gestisce il disallineamento in modo proattivo, con analisi BOM e risk management, e visibilità sulla disponibilità fino a dieci anni.' )
					. ees_b_list(
						array(
							'Monitoraggio continuo dei componenti critici',
							'Canali secondari certificati con ispezione incoming dedicata (verifiche ottiche, X-Ray, controlli secondo standard IPC)',
							'Magazzino in ambiente ad umidità controllata, tracciato per lotto e per cliente',
							'Buffer stock, consignment stock e Kanban',
						)
					)
				)
				. ees_b_details(
					'Imballi e spedizioni',
					ees_b_list(
						array(
							'Buste ESD-safe individuali, scatole con separatori a nido d’ape, soluzioni personalizzate',
							'Ogni unità associata al proprio seriale e registrata fino alla consegna',
							'Spedizioni worldwide via terra, aerea o mare con corrieri conformi agli standard qualità EES',
							'I rientri seguono lo stesso sistema di tracciabilità documentata',
						)
					)
				),
				'ees-section'
			),
	);

	$pages['sviluppo-e-prototipazione'] = array(
		'parent'  => 'servizi',
		'title'   => 'Sviluppo e prototipazione',
		'heading' => 'Dall’idea al progetto. Prototipi già pronti per la serie.',
		'eyebrow' => 'Servizi · 01',
		'excerpt' => 'Ingegneri hardware, software e firmware al fianco del tuo team: PCB Physical Design, simulazioni SI/PI, NPI e prototipi su linea dedicata.',
		'order'   => 1,
		'content' =>
			ees_b_p( 'Dal CAD al primo campione, operiamo già in logica di produzione. Le attività di NPI vengono eseguite con gli stessi parametri e profili della serie: <strong>si debugga il progetto, mai la manifattura</strong>.', 'ees-lead' )
			. ees_b_columns(
				array(
					ees_b_card( 'PCB Physical Design', 'Layout ad alta complessità, stack-up avanzati, rigid-flex, librerie 3D dedicate.' ),
					ees_b_card( 'Signal & Power Integrity', 'Simulazione SI/PI pre-produzione per eliminare le iterazioni sul prototipo.' ),
					ees_b_card( 'NPI Engineering', 'DFM, DFA, analisi BOM, verifica obsolescenza, pacchetto dati produzione completo.' ),
				),
				'ees-cards'
			)
			. ees_b_group(
				ees_b_h( 'Analisi e supporto ingegneristico' )
				. ees_b_p( 'Ingegneri hardware, software e firmware EES a disposizione del cliente: nuovi sviluppi, rifacimenti, evoluzioni di prodotti esistenti, copertura di obsolescenze, porting su nuove tecnologie.' )
				. ees_b_p( 'Affianchiamo il tuo team quando serve una competenza specifica. Lo sostituiamo quando serve un team intero.' ),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'PCB Design & Simulation' )
				. ees_b_p( 'La qualità di un prodotto elettronico si decide prima che il primo componente venga posizionato. Per questo il processo inizia dal PCB Physical Design, <strong>come primo atto di controllo ingegneristico</strong>.' )
				. ees_b_p( 'Prima del primo prototipo il progetto viene validato virtualmente (Signal e Power Integrity). L’obiettivo: ridurre a uno solo il ciclo di prototipazione fisico e comprimere il time-to-market.' )
				. ees_b_details(
					'Dettagli tecnici del design',
					ees_b_list(
						array(
							'Layout digital high speed, analog e power, rigid-flex',
							'Architetture DDR4 e stack-up avanzati',
							'Libreria 3D dedicata e documentazione personalizzata sulle specifiche del cliente',
							'A valle del design: analisi DFM e DFA, definizione degli MPN acquistabili, verifica di obsolescenza e disponibilità',
						)
					)
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Prototipazione & NPI' )
				. ees_b_p( 'Una linea prototipale dedicata con team specializzato. In questa fase l’iterazione è parte del valore: modifiche filate, rework controllati, evoluzioni del layout gestite senza ricominciare da capo.' )
				. ees_b_quote( 'Si debugga il progetto. Mai la manifattura.' )
				. ees_b_details(
					'Capacità tecniche',
					ees_b_list(
						array(
							'Lead time 48–72 h per SMT standard',
							'Linea NPI dedicata, non condivisa con la serie',
							'DFM review inclusa a ogni preventivo',
							'Stessi parametri, pasta e profili della produzione',
							'Transizione NPI → serie senza ri-qualifica del processo',
							'Supporto al BOM sourcing per componenti critici',
						)
					)
				),
				'ees-section'
			),
	);

	$pages['produzione'] = array(
		'parent'  => 'servizi',
		'title'   => 'Produzione',
		'heading' => 'Tre linee SMT per la serie. Una dedicata ai prototipi.',
		'eyebrow' => 'Servizi · 02',
		'excerpt' => 'Sourcing, assemblaggio SMT e THT, rivestimenti conformi. Un flusso integrato governato da parametri validati e da un sistema MES che registra ogni fase per ogni seriale.',
		'order'   => 2,
		'content' =>
			ees_b_p( 'Ogni lotto è stabile e ripetibile perché il processo che lo genera lo è. <strong>Produzione conforme IPC-A-610 Classe 3</strong> per applicazioni ad alta affidabilità.', 'ees-lead' )
			. ees_b_group(
				ees_b_h( 'Assemblaggio SMT' )
				. ees_b_p( 'Stencil printer, SPI 3D in-line, due Pick & Place Mycronic con test elettrico pre-montaggio, reflow. SPI e Pick & Place comunicano in tempo reale: ogni deriva di deposito viene corretta sul piazzamento successivo.' )
				. ees_b_p( 'Componenti da 01005 a BGA, LGA, QFN: ogni unità tracciata, ogni componente associato al lotto di provenienza.' )
				. ees_b_details(
					'Capacità tecniche SMT',
					ees_b_list(
						array(
							'µBGA pitch 0.4 mm, 01005, CSP, QFN',
							'Fine pitch fino a 0.3 mm',
							'Rifusione in azoto (N₂) e Vapour Phase',
							'Vapour Phase con vuoto: void &lt; 2% su BGA',
							'3 linee SMT, fino a 100.000 CPH cadauna',
							'Nove macchine Mycronic, oltre 350 feeder per linea per BOM complesse',
							'IPC-A-610 Classe 3 su tutta la produzione',
						)
					)
				)
				. ees_b_details(
					'Deposizione della pasta e SPI 3D',
					ees_b_p( 'La pasta saldante viene depositata con serigrafia automatizzata ERSA o con jet printing non contattivo Mycronic MY700J, scelto in fase di industrializzazione. Il jet printing copre i casi che lo stencil non copre: schede 3D, geometrie fuori standard, pad al di sotto del piano zero, prototipazione senza maschera.' )
					. ees_b_p( 'L’SPI 3D misura volume, altezza, area e forma di ogni pad prima del piazzamento e lavora in closed loop con serigrafica, jet printer, Pick&Place e AOI.' )
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Saldatura' )
				. ees_b_p( 'Il profilo termico viene definito e validato per ciascuna PCB.' )
				. ees_b_list(
					array(
						'<strong>Reflow a convezione forzata in azoto</strong> [DA VERIFICARE: il sito indica sia 24 sia 26 zone termiche] per rampe controllate e uniformità termica anche su schede ad alta massa termica',
						'<strong>Vapour Phase con tecnologia Multi-Vacuum</strong> per le applicazioni ad alta criticità: distribuzione termica omogenea, eliminazione dei void, profilo altamente ripetibile',
					),
					'ees-checklist'
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'THT & Press-fit' )
				. ees_b_p( 'Saldatura manuale eseguita da operatori certificati IPC, saldatura selettiva, saldatura a onda con doppio pozzetto lead-free e press-fit con pressa elettropneumatica controllata. Per ogni inserzione press-fit viene generato un grafico forza-corsa associato al seriale della scheda.' )
				. ees_b_details(
					'Capacità tecniche THT',
					ees_b_list(
						array(
							'Saldatura selettiva ERSA',
							'Saldatura ad onda per volumi medio-alti',
							'Saldatura manuale su banchi ESD certificati',
							'Press-fit con controllo elettronico della forza',
							'Log di processo per ogni inserzione',
							'IPC-A-610 Classe 3, operatori certificati Specialist',
						)
					)
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Conformal Coating e processi speciali' )
				. ees_b_p( 'Coating selettivo con sistema Mycronic MYC50: prima dell’erogazione una camera ad alta risoluzione verifica l’altezza dei componenti e il centramento delle keep-out area. Ispezione post-coating al 100% con tracciante UV.' )
				. ees_b_p( 'Il lavaggio preliminare con acqua deionizzata garantisce una <strong>contaminazione ionica inferiore a 1 μg/cm²</strong>.' )
				. ees_b_details(
					'Resine e processi disponibili',
					ees_b_list(
						array(
							'Camera verniciatura con controllo di temperatura e umidità relativa',
							'Resina acrilica: protezione base, reversibile',
							'Resina siliconica: da -55 °C a +200 °C',
							'Resina epossidica: massima resistenza chimica',
							'Resina poliuretanica: flessibilità e isolamento',
							'Ispezione UV e documentazione fotografica per scheda',
							'Potting, reballing, wire bonding su substrati IMS, DCB e AlSiC per moduli ibridi di potenza',
						)
					)
				),
				'ees-section'
			),
	);

	$pages['test-e-analisi'] = array(
		'parent'  => 'servizi',
		'title'   => 'Test e analisi',
		'heading' => 'Nessuna scheda supera il gate senza evidenza oggettiva.',
		'eyebrow' => 'Servizi · 03',
		'excerpt' => 'AOI 3D e X-Ray Planar CT, Flying Probe, collaudo funzionale e ambientale, ATE custom. Ogni risultato è tracciato per seriale.',
		'order'   => 3,
		'content' =>
			ees_b_p( 'In EES il test non è una fase finale, ma <strong>un sistema di verifica integrato nel processo</strong>. Strategia di test, limiti di accettazione e copertura funzionale vengono definiti prima che la produzione inizi.', 'ees-lead' )
			. ees_b_quote( 'Il collaudo rende l’affidabilità misurabile.' )
			. ees_b_group(
				ees_b_h( 'Ispezione AOI 3D e X-Ray Planar CT' )
				. ees_b_p( 'AOI 3D e X-Ray Planar CT Saki lavorano in modo complementare su un’isola automatica dedicata. L’AOI 3D verifica presenza, polarità, planarità e giunti su entrambi i lati; l’X-Ray separa volumetricamente gli strati della PCBA lungo l’asse Z per i giunti sotto il corpo del componente. <strong>Non un confronto di immagine: una misura.</strong>' )
				. ees_b_p( 'Il sistema X-Ray Planar CT Saki ha ricevuto il premio come miglior innovazione EMS del 2024.' )
				. ees_b_details(
					'Strumentazione',
					ees_b_list(
						array(
							'Saki BF-3Di: AOI 3D, 18 µm di precisione',
							'Saki AXI 3Xi-M110: X-Ray tomografica inline',
							'Nikon Metrology XT V 160: X-Ray 160 kV, 5 assi',
							'CT volumetrico per analisi BGA, LGA, QFN',
							'Misura di void, cricche, ponti non visibili otticamente',
							'Algoritmi assistiti da intelligenza artificiale che riducono i falsi NG',
							'Report IPC completo per ogni lotto prodotto',
						)
					)
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Collaudo elettrico, senza fixture' )
				. ees_b_p( 'Flying Probe SPEA a sei sonde (quattro superiori, due inferiori) su entrambi i lati del PCB in simultanea. Test completo anche su lotti ridotti e schede ad alta densità, senza attendere l’attrezzatura. Per produzioni a volume si possono integrare fixture bed-of-nails.' )
				. ees_b_details(
					'Cosa verifichiamo',
					ees_b_list(
						array(
							'Continuità elettrica e assenza di open/short',
							'Valori dei componenti passivi, orientamento e funzionalità dei discreti',
							'In-Circuit Test, Short Circuit Test al 100%, Nodal Impedance Test, Open Pin Scan, Power-On Test',
							'Copertura di test &gt; 98% sui nodi accessibili',
							'Report digitale associato al seriale, nel Manufacturing Data Package',
						)
					)
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Collaudo funzionale e ambientale' )
				. ees_b_p( 'Il collaudo elettrico accerta che la scheda sia assemblata correttamente. <strong>Il collaudo funzionale accerta che faccia ciò per cui è stata progettata</strong>, su banchi forniti dal cliente o sviluppati internamente.' )
				. ees_b_list(
					array(
						'Gate progressivi integrati nella produzione a batch',
						'Camera climatica interna per prove di stabilità termica e failure analysis',
						'Environmental Stress Screening presso partner esterni qualificati, con esiti associati al seriale',
					),
					'ees-checklist'
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'EES Test Equipment' )
				. ees_b_p( 'Quando il collaudo standard non basta, la divisione interna EES Test Equipment progetta l’attrezzatura che serve: ATE custom, fixture, banchi funzionali e architetture Rack & Stack. Ogni sistema nasce dall’analisi FMECA del prodotto.' )
				. ees_b_details(
					'Architetture supportate',
					ees_b_list(
						array(
							'Flying Probe, Boundary Scan e collaudo funzionale automatizzato in configurazione ibrida',
							'Sistemi FPGA per l’elaborazione in tempo reale di grandi volumi di dati',
							'Qualifica di link multigigabit: SERDES, JESD204, PCIe, SpaceWire, 10G+',
							'Soluzioni RF e microwave con analisi spettrale e misura del rumore di fase',
							'Supporto FPGA, MCU, Wi-Fi, Bluetooth, CAN, RS-485',
							'Attrezzature validate prima dell’uso e mantenute sotto controllo configurazione',
						)
					)
				),
				'ees-section'
			),
	);

	/* ---------------------------------------------------------------- Settori */
	$pages['settori'] = array(
		'title'   => 'Settori',
		'heading' => 'Uno standard per tutti i settori. Il più alto che esiste.',
		'eyebrow' => 'Settori',
		'excerpt' => 'Ogni settore ha le sue regole, i suoi vincoli e una lunga serie di parametri non negoziabili. Conoscerli non basta: bisogna averli attraversati, con metodo.',
		'order'   => 2,
		'content' => ees_b_sc( '[ees_sectors]' )
			. ees_b_p( 'Abbiamo costruito il nostro standard nei contesti critici dove il piano B non esiste. È lo stesso che portiamo in ogni progetto, qualunque sia il settore.', 'ees-lead' ),
	);

	$trace_block = ees_b_group(
		ees_b_h( 'La totale tracciabilità è la nostra condizione di partenza.' )
		. ees_b_p( 'Il sistema registra ogni componente per numero di seriale, ogni operatore per fase, ogni macchina per operazione. Lo storico è consultabile per ogni unità prodotta.' )
		. ees_b_list(
			array(
				'Codifica componenti dall’ingresso a magazzino fino alla scheda finale',
				'Storico completo per lotto e per seriale, consultabile nel tempo',
				'Tracciamento operatori certificati per ogni fase produttiva',
			),
			'ees-checklist'
		),
		'ees-section ees-section--panel'
	);

	$sector = function ( $data ) use ( $trace_block ) {
		$faq = '';
		foreach ( $data['faq'] as $q => $a ) {
			$faq .= ees_b_details( $q, ees_b_p( $a ) );
		}
		return ees_b_p( $data['intro'], 'ees-lead' )
			. ees_b_group( ees_b_h( 'Criticità operative' ) . ees_b_list( $data['issues'], 'ees-checklist' ), 'ees-section' )
			. ees_b_group( ees_b_h( $data['approach_title'] ) . implode( '', array_map( 'ees_b_p', $data['approach'] ) ), 'ees-section' )
			. $trace_block
			. ees_b_group(
				ees_b_h( 'Servizi rilevanti per il settore' )
				. ees_b_list( $data['services'], 'ees-checklist' )
				. ees_b_details( 'Capacità tecniche e standard', ees_b_list( $data['caps'] ) ),
				'ees-section'
			)
			. ees_b_group( ees_b_h( 'Domande frequenti' ) . $faq, 'ees-section ees-faq' )
			. ees_b_sc( '[ees_cta title="' . esc_attr( $data['cta_title'] ) . '" text="' . esc_attr( $data['cta_text'] ) . '"]' );
	};

	$pages['settore-aerospazio-e-difesa'] = array(
		'parent'    => 'settori',
		'title'     => 'Aerospazio e difesa',
		'heading'   => 'Un solo standard operativo: il margine di errore zero.',
		'excerpt'   => 'PCBA per satelliti, sistemi missilistici e comunicazioni critiche: testate per vibrazioni, shock termici e radiazioni, devono funzionare al primo avvio.',
		'image'     => 'sectors/aerospazio-500.webp',
		'image_alt' => 'Stazione spaziale in orbita sopra la Terra',
		'secondary_label' => 'Scarica il certificato EN 9100 (PDF)',
		'secondary_url'   => $cert . 'CERT_00755_ITA_ENG_2026341406.pdf',
		'order'     => 1,
		'content'   => $sector(
			array(
				'intro'          => 'Ogni PCBA fa parte di un sistema più grande che non può permettersi interruzioni. Le schede sono destinate a satelliti, sistemi missilistici, comunicazioni critiche. Devono sopravvivere a vibrazioni, shock termici, radiazioni, e funzionare al primo avvio, senza possibilità di intervento.',
				'issues'         => array(
					'<strong>Tracciabilità completa</strong>, configurazione sotto controllo, ogni non conformità gestita con metodo formale prima della consegna',
					'<strong>Supply chain controllata end-to-end</strong>: fornitori qualificati, canali verificati, componenti critici monitorati contro l’obsolescenza',
					'<strong>Processi speciali</strong> eseguiti da personale con qualifiche specifiche: Conformal Coating, Potting, saldatura in camera bianca',
					'<strong>FAI e Environmental Stress Screening</strong> come parte del ciclo standard',
				),
				'approach_title' => 'Il processo è costruito per questo settore. Non adattato.',
				'approach'       => array(
					'La certificazione <strong>EN 9100</strong> è la struttura operativa dentro cui EES lavora da anni. Ogni unità riceve un seriale univoco; il sistema MES governa il flusso in modo configuration-controlled: nessun gate si apre se il precedente non è chiuso e documentato.',
					'Le non conformità vengono gestite con analisi delle cause radice, azioni correttive e notifica formale. Quando il progetto è ancora in definizione, EES entra con DFM, DFA e DFT per ridurre i rischi prima che la scheda tocchi la linea.',
				),
				'services'       => array(
					'<strong>Analisi e supporto ingegneristico</strong>: PCB Physical Design, integrità di segnale e di potenza, DFM, DFA, DFT, supporto alla certificazione CE',
					'<strong>Assemblaggio SMT</strong>: SPI, 2 Pick & Place Mycronic per linea, Vapour Phase in-line con vuoto o reflow in azoto',
					'<strong>Ispezione AOI 3D e X-Ray Planar CT</strong>: criteri IPC-A-610 Classe 3, risultati per seriale disponibili per audit',
					'<strong>Test Engineering</strong>: Flying Probe SPEA, ATE custom con supporto SpaceWire, SERDES, RF e microwave, analisi FMECA',
					'<strong>Conformal Coating</strong>: Mycronic MYC50 selettivo, ispezione UV al 100%, contaminazione ionica &lt; 1 μg/cm²',
				),
				'caps'           => array(
					'Vapour Phase Multi-Vacuum per la riduzione dei void su pad termici e package di potenza',
					'X-Ray Planar CT Saki (miglior innovazione EMS 2024) per i giunti interni su BGA',
					'ATE custom per link multigigabit SpaceWire, SERDES, JESD204 e soluzioni RF e microwave',
					'Standard di riferimento: EN 9100, IPC-A-610 Classe 3, IPC J-STD-001, ECSS, MIL-STD',
				),
				'faq'            => array(
					'Operate secondo EN 9100?' => 'Sì. EES è certificata EN 9100. La certificazione copre l’intero sistema di gestione integrato e si traduce in controllo della configurazione, gestione documentale strutturata, qualifica dei processi speciali e tracciabilità completa materiale-processo-prodotto.',
					'Come gestite il First Article Inspection?' => 'Il FAI viene eseguito secondo EN 9102 sulle unità previste dal piano di esecuzione. L’avanzamento alle build successive avviene solo dopo l’approvazione delle evidenze richieste. Tutta la documentazione confluisce nel Manufacturing Data Package.',
					'Gestite componenti a lungo lead time e rischio obsolescenza?' => 'Sì. EES pianifica l’approvvigionamento dei componenti critici in anticipo rispetto alla schedula di produzione. La disponibilità può essere garantita fino a dieci anni attraverso buffer stock gestito in ambiente controllato.',
				),
				'cta_title'      => 'Hai un programma aerospazio o difesa? Parliamone.',
				'cta_text'       => 'Il primo passo è capire lo stadio del progetto e i requisiti di programma.',
			)
		),
	);

	$pages['settore-automotive'] = array(
		'parent'    => 'settori',
		'title'     => 'Automotive',
		'heading'   => 'Veloci nello sviluppo. Intransigenti sulla sicurezza.',
		'excerpt'   => 'ADAS, frenata, steering elettrico, gestione batteria: velocità di sviluppo e requisiti safety-critical nello stesso progetto, con tracciabilità totale.',
		'image'     => 'sectors/automotive-500.webp',
		'image_alt' => 'Veicolo elettrico',
		'order'     => 2,
		'content'   => $sector(
			array(
				'intro'          => 'L’elettronica è diventata il cuore del veicolo: ADAS, controllo della frenata, steering elettrico, gestione della batteria. Ogni funzione safety-critical passa da una PCBA che deve reggere vibrazioni, escursioni termiche, umidità e interferenze elettromagnetiche.',
				'issues'         => array(
					'<strong>Velocità di sviluppo e requisiti safety-critical</strong> nello stesso progetto',
					'<strong>Cicli di iterazione rapidi</strong>: revisioni frequenti, specifiche che cambiano in corso d’opera',
					'Ogni <strong>parametro tracciato</strong>, ogni <strong>variazione gestita</strong> formalmente',
					'<strong>Dal prototipo alla serie</strong>: stesso processo, dall’inizio',
				),
				'approach_title' => 'Dal primo prototipo alla serie, senza cambiare processo.',
				'approach'       => array(
					'Analisi DFM, DFA e DFT prima che il progetto tocchi la linea, prototipazione rapida su linea dedicata per validare velocemente le revisioni, produzione in serie con lo stesso processo validato in NPI.',
					'Ogni unità riceve un seriale univoco. Se il progetto cambia in corsa (e cambia sempre) la variazione è tracciata e gestita.',
				),
				'services'       => array(
					'<strong>Analisi e supporto ingegneristico</strong>: DFM, DFA, DFT, integrità di segnale e di potenza su schede ad alta densità',
					'<strong>Prototipazione & NPI</strong>: da 2 a 5 giorni su linea dedicata, rework certificato IPC',
					'<strong>Assemblaggio SMT</strong>: tre linee di serie e una di prototipazione, SPI 3D closed loop, Vapour Phase Multi-Vacuum',
					'<strong>Ispezione AOI 3D e X-Ray Planar CT</strong>: criteri IPC-A-610 Classe 3',
					'<strong>Test Engineering</strong>: Flying Probe SPEA, camera climatica per verifiche termiche',
					'<strong>Conformal Coating</strong>: ispezione UV al 100%, contaminazione ionica &lt; 1 μg/cm²',
				),
				'caps'           => array(
					'Componenti da 01005 fino a BGA, LGA e QFN',
					'Pick&Place Mycronic con oltre 350 feeder per linea',
					'Press-fit con profilo forza-corsa registrato per ogni inserzione',
					'ATE custom su architetture FPGA, microcontrollori e Boundary Scan',
					'Standard: ISO 9001:2015, IPC-A-610 Classe 3, IPC J-STD-001, AEC-Q su specifica cliente',
				),
				'faq'            => array(
					'Riuscite a gestire cicli di sviluppo rapidi con frequenti revisioni?' => 'Sì. La prototipazione rapida da 2 a 5 giorni su linea dedicata permette di validare le revisioni velocemente. Ogni modifica è tracciata: rework controllati, layout aggiornato, configurazione registrata. Quando il progetto arriva alla serie, il processo è già validato.',
					'Come gestite il passaggio dalla prototipazione alla serie?' => 'Il processo validato in NPI non viene riscritto: viene replicato. La configurazione è congelata prima dei lotti, la stabilità verificata nelle prime build. Il Manufacturing Data Package garantisce che ogni unità di serie sia prodotta con lo stesso processo del prototipo validato.',
					'Le vostre schede resistono alle condizioni ambientali del veicolo?' => 'Il Conformal Coating Mycronic MYC50, verificato al 100% con ispezione UV, protegge da umidità, contaminazione e vibrazioni. La camera climatica interna permette verifiche termiche prima della consegna; il Vapour Phase Multi-Vacuum riduce al minimo i void nei sistemi di potenza.',
					'Sviluppate attrezzature di collaudo specifiche?' => 'Sì. EES Test Equipment progetta ATE custom, fixture e banchi funzionali a partire dalle specifiche del prodotto, con Flying Probe, Boundary Scan e collaudo funzionale automatizzato.',
				),
				'cta_title'      => 'Sistema safety-critical con tempi stretti? Partiamo dal progetto.',
				'cta_text'       => 'Conosciamo la pressione sui cicli di sviluppo automotive. Il primo passo è capire lo stadio del progetto.',
			)
		),
	);

	$pages['settore-biomedicale'] = array(
		'parent'    => 'settori',
		'title'     => 'Biomedicale',
		'heading'   => 'Elettronica life-critical. Un solo standard: il più alto.',
		'excerpt'   => 'Monitor paziente, defibrillatori, imaging, impiantabili: PCBA che devono funzionare al primo avvio, con la documentazione per audit e validazione IQ/OQ/PQ.',
		'image'     => 'sectors/biomedicale-500.webp',
		'image_alt' => 'Apparecchiatura biomedicale',
		'order'     => 3,
		'content'   => $sector(
			array(
				'intro'          => 'Un dispositivo medicale non è un prodotto: è una responsabilità che non finisce mai. La PCBA dentro un monitor paziente, un defibrillatore, un sistema di imaging o un impiantabile deve funzionare al primo avvio e continuare a farlo nelle condizioni più critiche.',
				'issues'         => array(
					'<strong>Validazione del processo produttivo</strong> rigorosa e documentata: ogni fase tracciata, ogni lotto identificabile per l’intera vita del prodotto',
					'<strong>Miniaturizzazione</strong>: componenti sempre più piccoli, giunti sempre più critici',
					'<strong>Contaminazione ionica</strong>: un rischio reale per la longevità del dispositivo e la sicurezza del paziente',
					'<strong>Supply chain controllata end-to-end</strong>: un componente non autentico non ha secondo appello',
				),
				'approach_title' => 'Lo standard che applichiamo in sala operatoria nasce dall’aerospazio.',
				'approach'       => array(
					'Il lavaggio con acqua deionizzata garantisce una <strong>contaminazione ionica inferiore a 1 μg/cm²</strong> su ogni scheda. Il Conformal Coating è selettivo, con ispezione automatica UV al 100%.',
					'Il <strong>Manufacturing Data Package</strong> consegna una tracciabilità completa e verificabile: la stessa evidenza che serve per sostenere un audit regolatorio o una validazione di processo.',
				),
				'services'       => array(
					'<strong>Analisi e supporto ingegneristico</strong>: DFM, DFA, DFT prima della validazione, supporto alla certificazione CE',
					'<strong>Prototipazione & NPI</strong>: da 2 a 5 giorni su linea dedicata, lo stesso standard della serie',
					'<strong>Assemblaggio SMT</strong>: da 01005 a BGA e QFN, tracciabilità componente per componente',
					'<strong>Ispezione AOI 3D e X-Ray Planar CT</strong>: risultati associati al seriale per ogni unità',
					'<strong>Conformal Coating</strong>: verifica preliminare degli ingombri, ispezione UV al 100%',
					'<strong>Test Engineering</strong>: Flying Probe SPEA, collaudo funzionale, ATE custom su specifica',
				),
				'caps'           => array(
					'Lavaggio multistadio con acqua deionizzata, anche sotto package complessi',
					'Contaminazione ionica &lt; 1 μg/cm², misurata e registrata nel Manufacturing Data Package',
					'Vapour Phase Multi-Vacuum per la longevità del giunto',
					'X-Ray Planar CT Saki per analisi metallurgica su BGA',
				),
				'faq'            => array(
					'Come gestite la pulizia superficiale delle schede?' => 'Con sistemi automatici di lavaggio multistadio ad acqua deionizzata, che rimuovono residui di flussante, contaminanti ionici e particolato. Il livello di contaminazione viene misurato e documentato per ogni unità: il valore garantito è inferiore a 1 μg/cm².',
					'Come supportate la validazione del processo produttivo?' => 'Il Manufacturing Data Package raccoglie per ogni unità lotti dei materiali, parametri delle fasi critiche, esiti di ispezioni e collaudi ed evidenza delle rilavorazioni: la documentazione per le fasi IQ/OQ/PQ e per gli audit regolatori.',
					'Gestite componenti critici con rischio di obsolescenza?' => 'Sì. L’approvvigionamento è pianificato in anticipo e i componenti a rischio sono monitorati in continuo. La disponibilità può essere garantita fino a dieci anni con buffer stock in ambiente ad umidità controllata.',
				),
				'cta_title'      => 'Un dispositivo senza margine di errore? Parliamone.',
				'cta_text'       => 'Il team EES sa leggere una documentazione tecnica complessa ed entrare nel progetto quando serve.',
			)
		),
	);

	$pages['settore-ferroviario'] = array(
		'parent'    => 'settori',
		'title'     => 'Ferroviario',
		'heading'   => 'Progettate per durare decenni. Affidabili come il primo giorno.',
		'excerpt'   => 'Sistemi di potenza, alimentatori e sicurezza di bordo: PCBA che reggono vibrazioni, cicli termici e umidità per tutta la vita del sistema.',
		'image'     => 'sectors/ferroviario-500.webp',
		'image_alt' => 'Treno ad alta velocità',
		'order'     => 4,
		'content'   => $sector(
			array(
				'intro'          => 'Un sistema ferroviario dura vent’anni, trent’anni, a volte di più. In quel tempo le schede affrontano vibrazioni continue, shock meccanici, cicli termici estremi, umidità, interferenze elettromagnetiche. La priorità: che ogni scheda duri quanto il sistema che la ospita.',
				'issues'         => array(
					'<strong>Range termico ampio</strong>, vibrazioni costanti, esposizione prolungata ad agenti ambientali',
					'<strong>Cicli di vita che si misurano in decenni</strong>: i componenti diventano obsoleti prima del sistema',
					'<strong>Alternative qualificate e stock certificati</strong>, ogni variazione documentata',
					'<strong>Lotti medio-piccoli</strong> con ripetibilità assoluta nel tempo',
				),
				'approach_title' => 'Un processo ingegnerizzato per durare nel tempo.',
				'approach'       => array(
					'Conformal Coating Mycronic MYC50 selettivo con ispezione UV al 100% e lavaggio preliminare (contaminazione ionica &lt; 1 μg/cm²). Vapour Phase Multi-Vacuum per giunti con void minimi, critici per la tenuta dei sistemi di potenza.',
					'La gestione dell’obsolescenza è integrata nel servizio: disponibilità garantita fino a dieci anni con buffer stock in magazzino ad umidità controllata.',
				),
				'services'       => array(
					'<strong>THT & Press-fit</strong>: selettiva, onda, manuale certificata IPC; grafico forza-corsa per ogni inserzione',
					'<strong>Prototipazione & NPI</strong>: da 2 a 5 giorni su linea dedicata',
					'<strong>Conformal Coating</strong>: ispezione UV al 100%, lavaggio con acqua deionizzata',
					'<strong>Test Engineering</strong>: Flying Probe SPEA, camera climatica interna, ATE custom per sicurezza e potenza',
					'<strong>Supporto operativo</strong>: obsolescenza, buffer e consignment stock, riparazioni per rientri dal campo',
				),
				'caps'           => array(
					'Vapour Phase Multi-Vacuum: void minimi su pad termici e package di potenza',
					'Press-fit elettropneumatico con profilo forza-corsa per seriale',
					'Camera climatica interna per verifiche in temperatura',
					'X-Ray Planar CT Saki: analisi metallurgica su BGA, risultati per seriale',
				),
				'faq'            => array(
					'Come garantite la ripetibilità su lotti distanziati nel tempo?' => 'La configurazione di ogni prodotto viene congelata nel sistema MES prima dell’avvio della serie. Quando un nuovo lotto parte, anche anni dopo, il processo riprende esattamente dove era stato lasciato. Ogni variazione passa da un change control formale.',
					'Come gestite l’obsolescenza su cicli di vita lunghi?' => 'Con monitoraggio continuo, analisi periodiche e piani di mitigazione. La disponibilità può essere garantita fino a dieci anni con buffer stock certificato e tracciato per lotto. Ogni sostituzione rispetto alla BOM originale è documentata e autorizzata.',
					'Il Conformal Coating è adatto alle condizioni del ferroviario?' => 'Sì. Copertura selettiva verificata al 100% con ispezione UV; il lavaggio porta la contaminazione ionica sotto 1 μg/cm², eliminando i residui che accelerano la corrosione in ambienti umidi.',
					'Gestite la riparazione di schede rientrate dal campo?' => 'Sì. Il team post-vendita gestisce analisi delle cause radice, riparazione e collaudo. Il rework è eseguito da operatori IPC-A-610 Specialist e Trainer con gli stessi criteri della serie. Ogni intervento è tracciato.',
				),
				'cta_title'      => 'Stai progettando qualcosa che deve durare decenni? Partiamo da lì.',
				'cta_text'       => 'Il primo passo è capire il progetto, dove siete e quali vincoli avete.',
			)
		),
	);

	$pages['settore-industriale'] = array(
		'parent'    => 'settori',
		'title'     => 'Industriale',
		'heading'   => 'La complessità è già parte dei nostri processi.',
		'excerpt'   => 'BOM complesse, lotti variabili, specifiche che evolvono: un processo stabile che assorbe le variabili senza perdere il controllo.',
		'image'     => 'sectors/industriale-500.webp',
		'image_alt' => 'Impianto industriale automatizzato',
		'order'     => 5,
		'content'   => $sector(
			array(
				'intro'          => 'Nell’industria avanzata i progetti non seguono tutti lo stesso percorso. I lotti cambiano, le BOM evolvono, le specifiche si aggiornano in corso d’opera. Quello che non cambia è la necessità di un processo stabile che assorba queste variabili.',
				'issues'         => array(
					'<strong>Progetti che cambiano in corso d’opera</strong>: revisioni di layout, sostituzioni di componenti, variazioni alle specifiche',
					'<strong>BOM complesse</strong>, componenti critici soggetti a variazioni di disponibilità, lotti di dimensioni variabili',
					'<strong>Entrare nelle fasi iniziali</strong> riduce drasticamente il margine di errore',
					'<strong>Time-to-market</strong> e un processo che non ricomincia da capo a ogni variazione',
				),
				'approach_title' => 'Flessibilità controllata. Dal primo schema alla produzione stabile.',
				'approach'       => array(
					'EES entra nel progetto industriale da dove serve: con un’intuizione grezza o con una documentazione completa, con un prototipo da validare o una serie da avviare.',
					'La struttura di co-design (DFM, DFA, DFT) ottimizza il progetto prima che arrivi in linea, riducendo i difetti e stabilizzando il processo prima della serie.',
				),
				'services'       => array(
					'<strong>Analisi e supporto ingegneristico</strong>: co-design, DFM, DFA e DFT, integrità di segnale e di potenza',
					'<strong>Prototipazione & NPI</strong>: da 2 a 5 giorni su linea dedicata',
					'<strong>Assemblaggio SMT</strong>: oltre 350 feeder per linea, SPI 3D closed loop',
					'<strong>THT & Press-fit</strong>: processo scelto in fase di industrializzazione',
					'<strong>Test Engineering</strong>: Flying Probe SPEA senza fixture, ideale per piccole e medie serie',
					'<strong>Supporto operativo</strong>: obsolescenza, buffer stock e Kanban, rework certificato IPC',
				),
				'caps'           => array(
					'Oltre 350 feeder per linea per produzioni ad alto mix',
					'Flying Probe SPEA: collaudo completo senza fixture dedicate',
					'Vapour Phase Multi-Vacuum su moduli di potenza',
					'ATE custom su FPGA, microcontrollori, Boundary Scan e letto d’aghi',
					'Standard: ISO 9001:2015, IPC-A-610 Classe 3, IPC J-STD-001',
				),
				'faq'            => array(
					'Gestite progetti con documentazione incompleta o in evoluzione?' => 'Sì. Il co-design con analisi DFM, DFA e DFT serve esattamente a tradurre un’intuizione in un progetto producibile. Le revisioni successive vengono gestite in modo tracciato senza ricominciare da capo.',
					'Come gestite piccole e medie serie con BOM complesse?' => 'Ogni linea dispone di oltre 350 feeder per ridurre i cambi formato. Il Flying Probe SPEA elimina tempi e costi dell’attrezzatura di collaudo, particolarmente rilevante per lotti ridotti.',
					'Offrite supporto alla definizione della test strategy?' => 'Sì, fa parte del co-design. Definire come si collauda un prodotto prima di produrlo riduce i difetti. EES Test Equipment sviluppa le attrezzature quando quelle standard non bastano.',
					'Come gestite i cambi di progetto a produzione avviata?' => 'Con un processo formale di change control: analisi degli impatti, aggiornamento della configurazione nel MES, documentazione nel Manufacturing Data Package. Il cliente sa sempre quale configurazione è stata prodotta in ogni lotto.',
				),
				'cta_title'      => 'Un progetto complesso e un partner che non gli sta dietro? Parliamone.',
				'cta_text'       => 'EES è costruita per muoversi con chi non si ferma. Il primo passo è capire il progetto.',
			)
		),
	);

	$pages['settore-ricerca-e-innovazione'] = array(
		'parent'    => 'settori',
		'title'     => 'Ricerca e innovazione',
		'heading'   => 'Ad alcune idee manca soltanto un partner che le realizzi.',
		'excerpt'   => 'Dal laboratorio al prodotto riproducibile: co-design DFM e DFT, lotti piccoli, tutela della proprietà intellettuale.',
		'image'     => 'sectors/innovazione-500.webp',
		'image_alt' => 'Laboratorio di ricerca',
		'order'     => 6,
		'content'   => $sector(
			array(
				'intro'          => 'Un progetto di ricerca non nasce con la documentazione completa. Nasce con un’ipotesi, una sfida tecnica, un obiettivo che nessuno ha ancora dimostrato di poter raggiungere. E con un ricercatore che sa cosa vuole ottenere.',
				'issues'         => array(
					'Il momento più critico è il passaggio <strong>dal laboratorio al prodotto riproducibile</strong>',
					'Un linguaggio ricco di <strong>vincoli impliciti, soggetto a revisioni continue</strong>',
					'La <strong>proprietà intellettuale</strong> è il bene più prezioso: EES non sviluppa prodotti propri',
					'<strong>Lotti piccoli</strong> e tecnologie spesso fuori dalle specifiche standard',
				),
				'approach_title' => 'Traduciamo l’intuizione in un processo controllato.',
				'approach'       => array(
					'EES entra quando l’idea è ancora in forma grezza. Il co-design con analisi DFM e DFT identifica i rischi produttivi prima che diventino costosi, definisce la test strategy dall’inizio e sceglie i processi speciali che il progetto richiede.',
					'Quando il progetto è maturo per la serie (anche piccola), il processo è già validato: non si ricomincia, si replica ciò che funziona.',
				),
				'services'       => array(
					'<strong>Analisi e supporto ingegneristico</strong>: co-design dall’inizio, SI/PI su architetture non standard',
					'<strong>Prototipazione & NPI</strong>: da 2 a 5 giorni su linea dedicata, revisioni tracciate',
					'<strong>Assemblaggio SMT</strong>: BOM complesse e non standard, da 01005 a BGA',
					'<strong>Test Engineering</strong>: Flying Probe SPEA per lotti piccoli e pezzi unici, test funzionali dedicati',
					'<strong>Conformal Coating e processi speciali</strong> definiti caso per caso',
				),
				'caps'           => array(
					'Pick&Place Mycronic: componenti fino a 01005 e BGA con passo fino a 0,35 mm',
					'Flying Probe SPEA a sei sonde: nessun costo di attrezzatura su lotti ridotti',
					'ATE custom: FPGA, RF e microwave, banchi per protocolli proprietari',
					'Laboratorio tomografico 3D per failure analysis durante lo sviluppo',
					'Standard: ISO 9001:2015, IPC-A-610 Classe 3, IPC J-STD-001',
				),
				'faq'            => array(
					'Lavorate con documentazione incompleta o in evoluzione?' => 'Sì, EES è strutturata esattamente per questo. La documentazione si costruisce insieme, man mano che il progetto matura, e le revisioni sono tracciate.',
					'Lavorate su lotti molto piccoli, anche pochi pezzi?' => 'Sì. La linea prototipale gestisce lotti da singole unità a piccole decine con lo stesso controllo della serie. Il Flying Probe elimina i costi di attrezzatura su pezzi unici.',
					'Come proteggete la proprietà intellettuale?' => 'EES non sviluppa prodotti propri: industrializza quelli dei clienti e non fa altro. La riservatezza è un requisito operativo, non una concessione contrattuale.',
					'Supportate il passaggio dalla R&S alla serie?' => 'Sì. Il processo validato in NPI non viene riscritto per la serie: viene replicato, senza gap di conoscenza.',
				),
				'cta_title'      => 'Un progetto che nessuno ha ancora realizzato? Raccontacelo.',
				'cta_text'       => 'Il primo passo è capire cosa state cercando di costruire. Da lì troviamo insieme come farlo.',
			)
		),
	);

	/* ---------------------------------------------------------------- Qualità */
	$pages['qualita-e-certificazioni'] = array(
		'title'           => 'Qualità e certificazioni',
		'heading'         => 'La vostra visione, certificata Hi-Rel.',
		'eyebrow'         => 'Qualità e certificazioni',
		'excerpt'         => 'Un Sistema di Gestione Integrato per qualità, ambiente, salute e sicurezza. Certificati scaricabili, operatori IPC certificati, membership IPC ed ERAI.',
		'secondary_label' => 'Scarica il certificato EN 9100 (PDF)',
		'secondary_url'   => $cert . 'CERT_00755_ITA_ENG_2026341406.pdf',
		'order'           => 3,
		'content'         =>
			ees_b_p( 'EES opera secondo un Sistema di Gestione Integrato che governa i processi produttivi in modo coerente lungo tutta la filiera, costruito per i requisiti dei settori più esigenti.', 'ees-lead' )
			. ees_b_quote( 'Tutte le nostre certificazioni attestano che il processo è verificabile.' )
			. ees_b_group(
				ees_b_h( 'Gli standard di aerospazio e difesa. Portati in ogni PCBA.' )
				. ees_b_p( 'La certificazione <strong>EN 9100</strong> è il riferimento per i sistemi qualità di aerospazio e difesa: ogni decisione di processo è documentata, ogni configurazione controllata, ogni non conformità gestita con metodo.' )
				. ees_b_p( '<strong>ISO 9001:2015</strong> è la base dell’intera operatività; <strong>ISO 14001</strong> estende il controllo alla gestione ambientale; <strong>ISO 45001</strong> applica la stessa attenzione alle condizioni di lavoro.' )
				. ees_b_sc( '[ees_certifications group="system"]' ),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Il processo è solido perché lo è chi lo esegue.' )
				. ees_b_p( 'Saldatura manuale, rilavorazione e riparazione sono affidate a operatori <strong>certificati IPC-A-610 e IPC J-STD-001</strong>, livelli Specialist e Trainer, secondo i criteri IPC Classe 3. Tutti gli operatori EES sono certificati IPC Specialist; internamente ci sono IPC Trainer.' )
				. ees_b_p( 'Il sistema MES verifica in automatico che ogni fase critica sia eseguita solo da personale abilitato per quella specifica operazione.' )
				. ees_b_sc( '[ees_certifications group="people"]' ),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Dentro l’ecosistema della qualità.' )
				. ees_b_p( 'La <strong>membership IPC</strong> garantisce standard aggiornati e Trainer interni. La <strong>membership ERAI</strong> introduce la mitigazione del rischio nella supply chain: ogni componente è verificato prima di arrivare in linea. La valutazione <strong>EcoVadis Bronze</strong> conferma l’impegno ESG.' )
				. ees_b_sc( '[ees_certifications group="membership"]' ),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Made in Italy, certificato.' )
				. ees_b_p( 'EES ha ottenuto la certificazione <strong>ITALYX – Manifattura</strong>, rilasciata da Bureau Veritas Italia: progettazione, ingegnerizzazione e produzione nella sede di Genova.' )
				. ees_b_sc( '[ees_certifications group="origin"]' )
				. ees_b_p( 'Documenti: <a href="https://ees.it/wp-content/uploads/2026/10/MSGI-Allegato_1-Politica-Integrata-QAS_Rev2.pdf">Politica Integrata QAS (PDF)</a> · <a href="https://ees.it/wp-content/uploads/2026/05/Codice-Etico-EES.pdf">Codice Etico (PDF)</a>' ),
				'ees-section'
			),
	);

	$pages['tracciabilita'] = array(
		'title'   => 'Tracciabilità',
		'heading' => 'Tracciamo tutto. È nel nostro DNA.',
		'eyebrow' => 'Tracciabilità',
		'excerpt' => 'Ogni PCBA riceve un seriale univoco e il sistema MES governa il flusso produttivo in modo digitale e continuo.',
		'order'   => 4,
		'content' =>
			ees_b_p( 'Ogni unità che esce da EES porta con sé la storia completa di ciò che è diventata: da dove vengono i componenti, come sono stati lavorati, cosa ha rilevato ogni ispezione, cosa ha misurato ogni collaudo. <strong>Dal 1987 questo è il modo in cui lavoriamo.</strong>', 'ees-lead' )
			. ees_b_sc( '[ees_timeline]' )
			. ees_b_group(
				ees_b_h( '01. Il controllo inizia prima della produzione.' )
				. ees_b_list(
					array(
						'Ogni lotto in ingresso è registrato, identificato e associato in modo univoco al proprio contenitore',
						'Componenti sensibili all’umidità stoccati in magazzini climatizzati sotto il 5% RH, con tempi di esposizione monitorati',
						'Fornitori selezionati e qualificati; ogni componente supera un’ispezione documentale prima di toccare la linea',
					),
					'ees-checklist'
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( '02. Ogni PCBA riceve un seriale univoco.' )
				. ees_b_p( 'Materiali, macchine, parametri di processo, esiti AOI e X-Ray, collaudi elettrici e funzionali, rilavorazioni, processi speciali: ogni informazione è legata al seriale, e nessun gate si apre se il precedente non è chiuso.' )
				. ees_b_details(
					'Cosa viene registrato, fase per fase',
					ees_b_list(
						array(
							'Pick&Place: registrazione componente per componente',
							'Press-fit: grafico forza-corsa automatico associato alla scheda',
							'Conformal Coating e Potting: parametri registrati per ogni lavorazione',
							'Genealogia di prodotto: l’intera vita produttiva di ogni unità, ricostruibile senza cercare',
						)
					)
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( '03. Un prodotto è completo se lo è la sua documentazione.' )
				. ees_b_p( 'Il <strong>Manufacturing Data Package</strong> raccoglie la tracciabilità completa di materiale, processo e prodotto per ogni seriale. È l’evidenza oggettiva per audit, failure analysis e validazioni di programma, e lo riceve chi commissiona, insieme a ciò che ha commissionato.' ),
				'ees-section'
			)
			. ees_b_quote( 'Ogni dato resta. Ogni passaggio conta.' ),
	);

	/* ---------------------------------------------------------------- Chi siamo */
	$pages['chi-siamo'] = array(
		'title'   => 'Chi siamo',
		'heading' => 'Voi guardate al futuro. Noi lo realizziamo per voi.',
		'eyebrow' => 'Chi siamo',
		'excerpt' => 'Dal 1987 il partner tecnico scelto quando l’affidabilità non è negoziabile e il margine di errore è zero.',
		'order'   => 5,
		'content' =>
			ees_b_p( 'Siamo nati con un’idea precisa: che la qualità di un sistema elettronico si decida prima ancora che il primo componente venga posizionato. Abbiamo costruito la nostra competenza nei settori più esigenti, e <strong>non abbiamo mai separato la progettazione dalla produzione, né la produzione dal collaudo</strong>.', 'ees-lead' )
			. ees_b_p( 'Oggi presidiamo l’intera filiera, dal PCB Physical Design al Manufacturing Data Package. Lo stesso processo, lo stesso standard, per ogni progetto.' )
			. ees_b_group(
				ees_b_h( 'Esperienza, metodo, attenzione al dettaglio.' )
				. ees_b_list(
					array(
						'<strong>1987</strong> anno di fondazione',
						'<strong>200+</strong> clienti in Italia e all’estero',
						'<strong>2.000</strong> commesse all’anno',
						'<strong>1.200</strong> codici nuovi',
						'<strong>100.000</strong> referenze a magazzino',
						'<strong>280.000+</strong> componenti SMD all’ora',
						'<strong>100%</strong> copertura ispezione AOI e X-Ray',
					),
					'ees-figures'
				),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'L’affidabilità nasce dalle persone.' )
				. ees_b_p( 'Ogni fase critica è eseguita da personale certificato, formato in modo continuo e abilitato dal sistema MES per quella specifica attività. Un reparto Test Engineering interno sviluppa e valida sistemi ATE con competenze hardware, software e meccaniche.' )
				. ees_b_details( 'Formazione', ees_b_p( 'Programmi di addestramento continuo, riesami periodici, aggiornamenti coordinati con gli standard IPC ed ECSS. Molti dei migliori professionisti di EES hanno iniziato e costruito la propria carriera qui.' ) )
				. ees_b_sc( '[ees_people]' )
				. ees_b_details( 'Continuità', ees_b_p( 'EES è alla seconda generazione direzionale e mantiene un turnover molto basso: know-how ed expertise restano costanti e confluiscono nel processo. L’automazione e l’intelligenza artificiale tolgono le parti ripetitive e liberano spazio per ciò che richiede giudizio ed esperienza.' ) ),
				'ees-section'
			)
			. ees_b_group(
				ees_b_h( 'Progetti finanziati' )
				. ees_b_p( 'Programmi di innovazione per prodotti e prototipi non ancora presenti sul mercato e per il potenziamento degli standard industriali. Il piano di investimenti cofinanziato con risorse <strong>PR FESR 2021-2027</strong> (progetto cofinanziato da FILSE) permette di acquisire macchinari e attrezzature all’avanguardia.' )
				. ees_b_details( 'Progetto ARgoNautic', ees_b_p( 'Sistema integrato di assistenza alla navigazione per mezzi navali in acque ristrette e ad alta densità di traffico: modulo di acquisizione dati hardware, motore di elaborazione cinematica, interfaccia in Realtà Aumentata e stazione di monitoraggio remoto.' ) )
				. ees_b_details( 'Progetto DIVER+', ees_b_p( 'Sensoristica indossabile nella muta e nel casco per valutare in tempo reale i parametri biologici del diver (commerciale, scientifico, militare o sportivo), con visualizzazione di informazioni e alert tramite proiezione olografica.' ) )
				. ees_b_p( '[DA COMPLETARE: loghi obbligatori PR FESR / FILSE / UE per gli obblighi di pubblicità]' ),
				'ees-section'
			),
	);

	/* ---------------------------------------------------------------- Contatti */
	$pages['contatti'] = array(
		'title'   => 'Contatti',
		'heading' => 'La vostra visione. La nostra realizzazione.',
		'eyebrow' => 'Contatti · Richiedi un preventivo',
		'excerpt' => 'Raccontaci il progetto e le prime specifiche tecniche. Non importa da dove parti: ti ricontatta un referente tecnico.',
		'order'   => 6,
		'content' => ees_b_group(
			ees_b_group( ees_b_sc( '[ees_form]' ), 'ees-contact__form' )
			. ees_b_group(
				ees_b_h( 'Ogni progetto critico inizia da una conversazione tecnica ben fatta.', 3 )
				. ees_b_sc( '[ees_contact_details]' )
				. ees_b_p( 'Dal 1987 siamo il partner tecnico scelto quando il margine di errore è zero. Certificati EN 9100 e ISO 9001:2015, IPC Member con personale certificato Specialist e Trainer. Tracciabilità completa materiale-processo-prodotto su ogni unità.', 'ees-small' ),
				'ees-contact__aside'
			),
			'ees-contact'
		),
	);

	$pages['privacy-policy'] = array(
		'title'   => 'Privacy Policy',
		'excerpt' => 'Informativa sul trattamento dei dati personali.',
		'order'   => 20,
		'content' => ees_b_p( '[DA COMPLETARE: testo dell’informativa privacy. Il testo attuale è su https://ees.it/privacy-policy/]' ),
	);

	return $pages;
}

/**
 * Clienti: [nome, file logo in assets/img/clients].
 */
function ees_demo_clients() {
	return array(
		array( 'CERN', 'cern' ),
		array( 'Leonardo', 'leonardo' ),
		array( 'INFN', 'infn' ),
		array( 'IIT', 'iit' ),
		array( 'Fincantieri', 'fincantieri' ),
		array( 'ABB', 'abb' ),
		array( 'Elt Group', 'eltgroup' ),
		array( 'D-Orbit', 'd-orbit' ),
		array( 'Rheinmetall', 'rheinmetall' ),
		array( 'OMP', 'omp' ),
		array( 'Sanitas', 'sanitas' ),
		array( 'Ericsson', 'ericsson' ),
		array( 'WASS', 'wass' ),
		array( 'Algodue', 'algodue' ),
		array( 'MBDA', 'mbda' ),
		array( 'Corticale', 'corticale' ),
		array( 'Instron', 'instron' ),
		array( 'Phase', 'phase' ),
	);
}

/**
 * Certificazioni (PDF ospitati oggi su ees.it).
 */
function ees_demo_certs() {
	$u = 'https://ees.it/wp-content/uploads/2026/';
	return array(
		array( 'title' => 'EN 9100:2018 – AS9100D – JISQ 9100:2016', 'text' => 'Qualità per aerospazio e difesa.', 'pdf' => $u . '05/CERT_00755_ITA_ENG_2026341406.pdf', 'group' => 'system' ),
		array( 'title' => 'ISO 9001:2015', 'text' => 'Sistema di gestione della qualità.', 'pdf' => $u . '05/Certificato-ISO-9001_Cert-n9101.EES1_EN.pdf', 'group' => 'system' ),
		array( 'title' => 'ISO 14001', 'text' => 'Gestione ambientale.', 'pdf' => $u . '05/CERT_21357_ITA_ISO14001_17-11-2025.pdf', 'group' => 'system' ),
		array( 'title' => 'ISO 45001', 'text' => 'Salute e sicurezza sul lavoro.', 'pdf' => $u . '05/CERT_21357_ITA_ISO45001_17-11-2025.pdf', 'group' => 'system' ),
		array( 'title' => 'IPC-A-610', 'text' => 'Operatori Specialist e Trainer, criteri Classe 3.', 'pdf' => '', 'group' => 'people' ),
		array( 'title' => 'IPC J-STD-001', 'text' => 'Operatori Specialist e Trainer.', 'pdf' => '', 'group' => 'people' ),
		array( 'title' => 'Membership IPC', 'text' => 'Standard aggiornati e Trainer interni.', 'pdf' => $u . '05/IPC-MemberShip-Certificate-1441408-EES-S.p.A.pdf', 'group' => 'membership' ),
		array( 'title' => 'Membership ERAI', 'text' => 'Mitigazione del rischio nella supply chain. [DA VERIFICARE: il PDF pubblicato riporta scadenza 2025]', 'pdf' => $u . '05/certificato-ERAI_scad-2025.pdf', 'group' => 'membership' ),
		array( 'title' => 'EcoVadis Bronze', 'text' => 'Valutazione ESG.', 'pdf' => '', 'group' => 'membership' ),
		array( 'title' => 'ITALYX – Made in Italy', 'text' => 'Manifattura, rilasciata da Bureau Veritas Italia.', 'pdf' => $u . '07/Certificato-ItalyX-Manifattura-EES-SPA.pdf', 'group' => 'origin' ),
	);
}

/**
 * Menu.
 */
function ees_demo_menus() {
	$sector_children = array();
	foreach ( array( 'settore-aerospazio-e-difesa', 'settore-automotive', 'settore-biomedicale', 'settore-ferroviario', 'settore-industriale', 'settore-ricerca-e-innovazione' ) as $s ) {
		$sector_children[] = array( 'page' => $s );
	}
	return array(
		'primary' => array(
			'name'  => 'Principale',
			'items' => array(
				array(
					'page'     => 'servizi',
					'children' => array(
						array( 'page' => 'sviluppo-e-prototipazione' ),
						array( 'page' => 'produzione' ),
						array( 'page' => 'test-e-analisi' ),
					),
				),
				array( 'page' => 'settori', 'children' => $sector_children ),
				array( 'page' => 'qualita-e-certificazioni' ),
				array( 'page' => 'tracciabilita' ),
				array( 'page' => 'chi-siamo' ),
				array( 'page' => 'contatti', 'title' => 'Contatti e preventivo' ),
			),
		),
		'footer'  => array(
			'name'  => 'Footer',
			'items' => array(
				array( 'page' => 'servizi' ),
				array( 'page' => 'settori' ),
				array( 'page' => 'qualita-e-certificazioni' ),
				array( 'page' => 'tracciabilita' ),
				array( 'page' => 'chi-siamo' ),
				array( 'page' => 'contatti' ),
			),
		),
		'legal'   => array(
			'name'  => 'Legale',
			'items' => array(
				array( 'page' => 'privacy-policy' ),
				array( 'url' => 'https://ees.it/cookie-policy', 'title' => 'Cookie Policy' ),
				array( 'url' => 'https://ees.it/condizioni-di-fornitura-ees/', 'title' => 'Condizioni di fornitura' ),
				array( 'url' => 'https://ees.it/condizioni-di-acquisto/', 'title' => 'Condizioni di acquisto' ),
				array( 'url' => 'https://ees.it/termini-e-condizioni/', 'title' => 'Termini e condizioni' ),
				array( 'url' => 'https://ees.it/wp-content/uploads/2026/05/Codice-Etico-EES.pdf', 'title' => 'Codice Etico' ),
				array( 'url' => 'https://ees.it/wp-content/uploads/2026/10/MSGI-Allegato_1-Politica-Integrata-QAS_Rev2.pdf', 'title' => 'Politica Integrata QAS' ),
				array( 'url' => 'https://ees.wallbreakers.it/', 'title' => 'Segnalazioni whistleblowing' ),
			),
		),
	);
}
