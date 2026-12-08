<?php
/**
 * Customizer: hero, numeri, sezioni della home, recapiti, form.
 * I default sono i testi estratti da ees.it (vedi docs/CONTENUTI.md).
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * Valori di default.
 *
 * @return array
 */
function ees_defaults() {
	static $d = null;
	if ( null !== $d ) {
		return $d;
	}
	$d = array(
		// Hero.
		'hero_eyebrow'      => 'PCBA ad alta affidabilità · Genova, dal 1987',
		'hero_title'        => 'Il massimo grado di affidabilità per ogni serie, e ogni progetto.',
		'hero_text'         => 'Dal 1987 siamo il partner tecnico per progetti dove il margine di errore è zero e l’affidabilità non è negoziabile.',
		'cta_label'         => 'Richiedi un preventivo',
		'cta_page'          => 0,
		'secondary_label'   => 'Scarica il certificato EN 9100 (PDF)',
		'secondary_file'    => 'https://ees.it/wp-content/uploads/2026/05/CERT_00755_ITA_ENG_2026341406.pdf',
		'trust'             => "EN 9100\nISO 9001:2015\nIPC-A-610 Classe 3\n200+ clienti\nDal 1987",
		'hero_3d'           => 1,
		'logo_dark'         => 0,

		// Numeri (Chi siamo → "Affidabili nel tempo").
		'stat1_value'       => '200+',
		'stat1_label'       => 'clienti in Italia e all’estero',
		'stat2_value'       => '2.000',
		'stat2_label'       => 'commesse all’anno',
		'stat3_value'       => '280.000+',
		'stat3_label'       => 'componenti SMD all’ora',
		'stat4_value'       => '100%',
		'stat4_label'       => 'copertura ispezione AOI e X-Ray',

		// Sezioni home.
		'clients_title'     => 'Ci affidano progetti dove l’errore non è un’opzione',
		'sectors_eyebrow'   => 'Settori',
		'sectors_title'     => 'Uno standard per tutti i settori. Il più alto che esiste.',
		'sectors_text'      => 'Ogni settore ha le sue regole. Il nostro standard è nato nei contesti dove il piano B non esiste, e lo portiamo in ogni progetto.',
		'services_eyebrow'  => 'Servizi',
		'services_title'    => 'Non promettiamo affidabilità. La incorporiamo nel processo.',
		'services_text'     => 'Progettiamo, prototipiamo, produciamo e collaudiamo in un flusso unico e controllato: stesse linee, stessi parametri, dal primo campione all’ultimo seriale.',
		'stats_eyebrow'     => 'Affidabili nel tempo',
		'stats_title'       => 'Esperienza, metodo, attenzione al dettaglio.',
		'quality_eyebrow'   => 'Qualità e certificazioni',
		'quality_title'     => 'Lo standard non si calibra sul cliente. Lo standard siamo noi.',
		'quality_text'      => 'Un Sistema di Gestione Integrato per qualità, ambiente, salute e sicurezza. Operatori certificati IPC-A-610 e J-STD-001, livelli Specialist e Trainer.',
		'trace_eyebrow'     => 'Tracciabilità',
		'trace_title'       => 'Tracciare è meglio di promettere.',
		'trace_text'        => 'Ogni PCBA riceve un seriale univoco. Materiali, macchine, parametri, ispezioni e collaudi restano legati a quell’unità, per sempre.',
		'step1_title'       => 'Sviluppo',
		'step1_text'        => 'Analisi ingegneristica, PCB Physical Design, simulazioni SI/PI, DFM e DFA. I prototipi nascono sulla linea NPI con gli stessi parametri della serie.',
		'step2_title'       => 'Produzione',
		'step2_text'        => 'Il sistema MES registra materiali, macchine e parametri per ogni seriale. Nel Pick&Place la registrazione avviene componente per componente.',
		'step3_title'       => 'Test',
		'step3_text'        => 'AOI 3D, X-Ray Planar CT, Flying Probe e collaudo funzionale. Ogni esito è associato al seriale: nessun gate si apre se il precedente non è chiuso.',
		'step4_title'       => 'Consegna',
		'step4_text'        => 'Il Manufacturing Data Package raccoglie la tracciabilità di materiale, processo e prodotto. Lo riceve chi commissiona, insieme al prodotto.',
		'audience_eyebrow'  => 'Un unico partner',
		'audience_title'    => 'La visione è vostra. L’affidabilità, nostra.',
		'aud1_title'        => 'Big project & company',
		'aud1_text'         => 'Programmi istituzionali, filiere complesse, requisiti qualitativi stringenti. Ci integriamo in processi già definiti, colmiamo i gap procedurali e reggiamo forniture ad alta criticità.',
		'aud2_title'        => 'Start-up',
		'aud2_text'         => 'Il tuo team resta concentrato sulla visione. La parte elettronica la gestiamo noi: dal primo prototipo fino alla serie, con processi già pronti a scalare.',
		'contact_eyebrow'   => 'Il tuo partner tecnico',
		'contact_title'     => 'Parliamo del tuo progetto.',
		'contact_text'      => 'Raccontaci la tua visione, il progetto e le prime specifiche tecniche. Se è realizzabile, lo realizzeremo.',

		// Recapiti.
		'company'           => 'EES SpA',
		'phone'             => '+39 010 6140492',
		'email'             => 'ees@ees.it',
		'address_legal'     => "Via Albareto 35, 16153\nGenova Sestri Ponente (GE)",
		'address_prod'      => "Via Buccari 49, 16153\nGenova Sestri Ponente (GE)",
		'maps_url'          => 'https://www.google.com/maps/place/EES+SpA/@44.4206057,8.8555559,17z',
		'linkedin'          => 'https://it.linkedin.com/company/ees-spa',
		'vat'               => '02860670104',
		'heavy_files_url'   => 'https://ees.cloud/',

		// Form.
		'form_recipient'    => '',
		'form_types'        => "Preventivo di produzione (assemblaggio schede / apparati)\nPrototipazione rapida e NPI\nProgettazione e PCB layout\nTest e attrezzature di collaudo\nAssistenza post vendita / RMA\nAltro",
		'privacy_url'       => '',
	);
	return $d;
}

add_action(
	'customize_register',
	function ( WP_Customize_Manager $wp ) {
		$d = ees_defaults();

		$wp->add_panel( 'ees', array( 'title' => __( 'EES — contenuti del tema', 'ees' ), 'priority' => 20 ) );

		$sections = array(
			'ees_hero'     => array(
				'title'  => __( 'Hero della home', 'ees' ),
				'fields' => array(
					'hero_eyebrow'    => array( __( 'Occhiello', 'ees' ), 'text' ),
					'hero_title'      => array( __( 'Titolo (H1)', 'ees' ), 'textarea' ),
					'hero_text'       => array( __( 'Sottotitolo (una frase)', 'ees' ), 'textarea' ),
					'cta_label'       => array( __( 'CTA primaria: testo (usato in tutto il sito)', 'ees' ), 'text' ),
					'cta_page'        => array( __( 'CTA primaria: pagina di destinazione', 'ees' ), 'dropdown-pages' ),
					'secondary_label' => array( __( 'CTA secondaria: testo (vuoto = nascosta)', 'ees' ), 'text' ),
					'secondary_file'  => array( __( 'CTA secondaria: URL del file (solo se esiste)', 'ees' ), 'url' ),
					'trust'           => array( __( 'Fascia di fiducia (una voce per riga)', 'ees' ), 'textarea' ),
					'hero_3d'         => array( __( 'Scena 3D attiva (con fallback statico automatico)', 'ees' ), 'checkbox' ),
				),
			),
			'ees_stats'    => array(
				'title'  => __( 'Numeri', 'ees' ),
				'fields' => array(
					'stats_eyebrow' => array( __( 'Occhiello', 'ees' ), 'text' ),
					'stats_title'   => array( __( 'Titolo', 'ees' ), 'text' ),
				),
			),
			'ees_home'     => array(
				'title'  => __( 'Sezioni della home', 'ees' ),
				'fields' => array(),
			),
			'ees_timeline' => array(
				'title'  => __( 'Timeline tracciabilità', 'ees' ),
				'fields' => array(),
			),
			'ees_contacts' => array(
				'title'  => __( 'Recapiti e footer', 'ees' ),
				'fields' => array(
					'company'         => array( __( 'Ragione sociale', 'ees' ), 'text' ),
					'phone'           => array( __( 'Telefono', 'ees' ), 'text' ),
					'email'           => array( __( 'Email', 'ees' ), 'email' ),
					'address_legal'   => array( __( 'Sede legale/operativa', 'ees' ), 'textarea' ),
					'address_prod'    => array( __( 'Sede produttiva', 'ees' ), 'textarea' ),
					'maps_url'        => array( __( 'Link mappa', 'ees' ), 'url' ),
					'linkedin'        => array( __( 'LinkedIn', 'ees' ), 'url' ),
					'vat'             => array( __( 'Partita IVA', 'ees' ), 'text' ),
					'heavy_files_url' => array( __( 'Link per file pesanti', 'ees' ), 'url' ),
				),
			),
			'ees_form'     => array(
				'title'  => __( 'Form preventivo', 'ees' ),
				'fields' => array(
					'form_recipient' => array( __( 'Email destinatario (vuoto = email amministratore)', 'ees' ), 'email' ),
					'form_types'     => array( __( 'Tipi di richiesta (uno per riga)', 'ees' ), 'textarea' ),
					'privacy_url'    => array( __( 'URL informativa privacy (vuoto = pagina Privacy di WordPress)', 'ees' ), 'url' ),
				),
			),
		);

		for ( $i = 1; $i <= 4; $i++ ) {
			/* translators: %d: numero */
			$sections['ees_stats']['fields'][ "stat{$i}_value" ] = array( sprintf( __( 'Numero %d: valore', 'ees' ), $i ), 'text' );
			/* translators: %d: numero */
			$sections['ees_stats']['fields'][ "stat{$i}_label" ] = array( sprintf( __( 'Numero %d: etichetta', 'ees' ), $i ), 'text' );
			/* translators: %d: fase */
			$sections['ees_timeline']['fields'][ "step{$i}_title" ] = array( sprintf( __( 'Fase %d: titolo', 'ees' ), $i ), 'text' );
			/* translators: %d: fase */
			$sections['ees_timeline']['fields'][ "step{$i}_text" ] = array( sprintf( __( 'Fase %d: testo', 'ees' ), $i ), 'textarea' );
		}
		foreach ( array( 'clients_title', 'sectors_eyebrow', 'sectors_title', 'sectors_text', 'services_eyebrow', 'services_title', 'services_text', 'quality_eyebrow', 'quality_title', 'quality_text', 'trace_eyebrow', 'trace_title', 'trace_text', 'audience_eyebrow', 'audience_title', 'aud1_title', 'aud1_text', 'aud2_title', 'aud2_text', 'contact_eyebrow', 'contact_title', 'contact_text' ) as $key ) {
			$sections['ees_home']['fields'][ $key ] = array( ucfirst( str_replace( '_', ' ', $key ) ), str_ends_with( $key, '_text' ) ? 'textarea' : 'text' );
		}

		foreach ( $sections as $section_id => $section ) {
			$wp->add_section( $section_id, array( 'title' => $section['title'], 'panel' => 'ees' ) );
			foreach ( $section['fields'] as $key => list( $label, $type ) ) {
				$sanitize = 'sanitize_text_field';
				if ( 'textarea' === $type ) {
					$sanitize = 'sanitize_textarea_field';
				} elseif ( 'url' === $type ) {
					$sanitize = 'esc_url_raw';
				} elseif ( 'email' === $type ) {
					$sanitize = 'sanitize_email';
				} elseif ( 'checkbox' === $type ) {
					$sanitize = 'absint';
				} elseif ( 'dropdown-pages' === $type ) {
					$sanitize = 'absint';
				}
				$wp->add_setting(
					'ees_' . $key,
					array(
						'default'           => $d[ $key ] ?? '',
						'sanitize_callback' => $sanitize,
					)
				);
				$wp->add_control(
					'ees_' . $key,
					array(
						'label'   => $label,
						'section' => $section_id,
						'type'    => $type,
					)
				);
			}
		}

		// Logo per sfondi scuri (il logo non si ricolora: serve il file ufficiale).
		$wp->add_setting( 'ees_logo_dark', array( 'default' => 0, 'sanitize_callback' => 'absint' ) );
		$wp->add_control(
			new WP_Customize_Media_Control(
				$wp,
				'ees_logo_dark',
				array(
					'label'       => __( 'Logo per sfondi scuri (versione bianca ufficiale)', 'ees' ),
					'description' => __( 'Se vuoto, il logo blu viene mostrato su una piastrina bianca. Non ricolorare il logo.', 'ees' ),
					'section'     => 'title_tagline',
					'mime_type'   => 'image',
				)
			)
		);
	}
);
