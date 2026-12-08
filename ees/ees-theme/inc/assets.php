<?php
/**
 * Caricamento di CSS, JS e font. Tutto locale, nessuna CDN.
 *
 * - assets/build/main.css  → stili (Vite)
 * - assets/build/main.js   → menu, header, GSAP/ScrollTrigger, form (tutte le pagine)
 * - assets/build/hero.js   → solo home; importa Three.js dinamicamente se il device lo regge
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * Versione di un file per il cache busting.
 *
 * @param string $rel Percorso relativo al tema.
 */
function ees_asset_ver( $rel ) {
	$file = EES_DIR . '/' . $rel;
	return file_exists( $file ) ? (string) filemtime( $file ) : EES_VERSION;
}

add_action(
	'wp_enqueue_scripts',
	function () {
		wp_enqueue_style( 'ees-main', EES_URI . '/assets/build/main.css', array(), ees_asset_ver( 'assets/build/main.css' ) );

		wp_enqueue_script( 'ees-main', EES_URI . '/assets/build/main.js', array(), ees_asset_ver( 'assets/build/main.js' ), array( 'in_footer' => true ) );
		wp_localize_script(
			'ees-main',
			'EES',
			array(
				'ajaxUrl' => admin_url( 'admin-post.php' ),
				'i18n'    => array(
					'required'   => __( 'Questo campo è obbligatorio.', 'ees' ),
					'email'      => __( 'Inserisci un indirizzo email valido, es. nome@azienda.it.', 'ees' ),
					'consent'    => __( 'Per inviare la richiesta serve il consenso al trattamento dei dati.', 'ees' ),
					'fileSize'   => __( 'Il file supera i 10 MB. Per file più pesanti usa ees.cloud.', 'ees' ),
					'fileType'   => __( 'Formato non supportato. Usa PDF, ZIP, JPG o PNG.', 'ees' ),
					'sending'    => __( 'Invio in corso…', 'ees' ),
					'error'      => __( 'Invio non riuscito. Riprova o scrivi a ees@ees.it.', 'ees' ),
					'fixErrors'  => __( 'Controlla i campi evidenziati.', 'ees' ),
					'menuOpen'   => __( 'Menu', 'ees' ),
					'menuClose'  => __( 'Chiudi', 'ees' ),
				),
			)
		);

		if ( is_front_page() ) {
			wp_enqueue_script( 'ees-hero', EES_URI . '/assets/build/hero.js', array(), ees_asset_ver( 'assets/build/hero.js' ), array( 'in_footer' => true ) );
		}

		// Il tema non usa gli stili dei blocchi globali che non servono.
		wp_dequeue_style( 'classic-theme-styles' );
	}
);

/* I bundle Vite sono moduli ES. */
add_filter(
	'script_loader_tag',
	function ( $tag, $handle ) {
		if ( in_array( $handle, array( 'ees-main', 'ees-hero' ), true ) ) {
			$tag = str_replace( '<script ', '<script type="module" ', $tag );
		}
		return $tag;
	},
	10,
	2
);

/*
 * Font Onest self-hosted: @font-face inline + preload dei pesi usati above the fold.
 */
add_action(
	'wp_head',
	function () {
		$base = EES_URI . '/assets/fonts/';
		foreach ( array( 400, 700 ) as $w ) {
			printf( '<link rel="preload" href="%s" as="font" type="font/woff2" crossorigin>' . "\n", esc_url( $base . "onest-latin-{$w}-normal.woff2" ) );
		}
		$latin     = 'U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD';
		$latin_ext = 'U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF';
		$css       = '';
		foreach ( array( 400, 500, 600, 700 ) as $w ) {
			foreach ( array( 'latin-ext' => $latin_ext, 'latin' => $latin ) as $subset => $range ) {
				$css .= sprintf(
					"@font-face{font-family:'Onest';font-style:normal;font-weight:%d;font-display:swap;src:url(%s) format('woff2');unicode-range:%s}",
					$w,
					esc_url( $base . "onest-{$subset}-{$w}-normal.woff2" ),
					$range
				);
			}
		}
		echo '<style id="ees-fonts">' . $css . '</style>' . "\n"; // phpcs:ignore WordPress.Security.EscapeOutput -- CSS costruito sopra con URL escapati.
		echo '<style id="ees-pattern">:root{--pcb-pattern:url(' . esc_url( EES_URI . '/assets/pcb/pattern.svg' ) . ')}</style>' . "\n";
		echo '<meta name="theme-color" content="#00055f">' . "\n";
	},
	1
);

/* Classe no-js → js prima del paint, per evitare flash di contenuti animati. */
add_action(
	'wp_head',
	function () {
		echo "<script>document.documentElement.classList.replace('no-js','js');</script>\n";
	},
	0
);

/* Performance: niente emoji script, niente oEmbed discovery non necessario. */
remove_action( 'wp_head', 'print_emoji_detection_script', 7 );
remove_action( 'wp_print_styles', 'print_emoji_styles' );
remove_action( 'wp_head', 'wp_oembed_add_discovery_links' );

/* Stili dell'editor coerenti col front-end. */
add_action(
	'enqueue_block_editor_assets',
	function () {
		wp_enqueue_style( 'ees-editor-fonts', EES_URI . '/assets/build/editor.css', array(), ees_asset_ver( 'assets/build/editor.css' ) );
	}
);
