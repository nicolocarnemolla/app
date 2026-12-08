<?php
/**
 * Scheda reale mostrata in home (hero + stack esploso).
 *
 * I file in assets/pcb/ sono generati da tools/pcb/build-pcb.mjs a partire
 * dall'ODB++ e dai Gerber di un progetto open hardware (vedi NOTICE.txt).
 * Qui leggiamo solo i metadati che servono al markup: layer, spessori, fonte.
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * URL di un file della scheda.
 *
 * @param string $file Nome del file in assets/pcb.
 */
function ees_pcb_url( $file = '' ) {
	return EES_URI . '/assets/pcb/' . ltrim( $file, '/' );
}

/**
 * Metadati della scheda (board.json senza geometria), con cache per richiesta.
 *
 * @return array{source: array, size: array, thickness: float, layers: array}|null
 */
function ees_pcb() {
	static $data = false;
	if ( false !== $data ) {
		return $data;
	}
	$data = null;
	$file = EES_DIR . '/assets/pcb/board.json';
	if ( is_readable( $file ) ) {
		$json = json_decode( (string) file_get_contents( $file ), true ); // phpcs:ignore WordPress.WP.AlternativeFunctions
		if ( is_array( $json ) && ! empty( $json['layers'] ) ) {
			$data = array(
				'source'    => $json['source'],
				'size'      => $json['size'],
				'thickness' => $json['thickness'],
				'layers'    => array_column( $json['layers'], null, 'id' ),
			);
		}
	}
	return $data;
}

/**
 * Colore del campione in legenda per ogni layer (stessi colori della scena).
 */
function ees_pcb_swatches() {
	return array(
		'components' => 'comp',
		'silk'       => 'silk',
		'mask'       => 'mask',
		'fcu'        => 'fcu',
		'drill'      => 'drill',
		'core'       => 'core',
		'bcu'        => 'bcu',
	);
}

/**
 * Strati raccontati nello stack esploso: step del Customizer → layer della scheda.
 * L'ordine segue la scheda dall'alto verso il basso.
 *
 * @return array<int, array{layers: string[], link: string}>
 */
function ees_pcb_story() {
	$page = static function ( $slug, $fallback ) {
		$p = get_page_by_path( $slug );
		return $p ? get_permalink( $p ) : $fallback;
	};
	return array(
		1 => array(
			'layers' => array( 'silk' ),
			'link'   => $page( 'tracciabilita', '#tracciabilita' ),
		),
		2 => array(
			'layers' => array( 'mask' ),
			'link'   => $page( 'qualita-e-certificazioni', '#qualita' ),
		),
		3 => array(
			'layers' => array( 'fcu', 'components' ),
			'link'   => $page( 'servizi/produzione', '#servizi' ),
		),
		4 => array(
			'layers' => array( 'core', 'drill' ),
			'link'   => $page( 'servizi/test-e-analisi', '#servizi' ),
		),
		5 => array(
			'layers' => array( 'bcu' ),
			'link'   => $page( 'servizi/sviluppo-e-prototipazione', '#servizi' ),
		),
	);
}

/**
 * Riga di attribuzione della scheda (licenza MIT: va mantenuta).
 */
function ees_pcb_credit() {
	$pcb = ees_pcb();
	if ( ! $pcb ) {
		return '';
	}
	$s = $pcb['source'];
	return sprintf(
		/* translators: 1: link al progetto, 2: licenza, 3: data della modifica */
		__( 'Scheda 3D: %1$s (licenza %2$s), modificato il %3$s: marchio rimosso, colori e layer adattati.', 'ees' ),
		'<a href="' . esc_url( $s['repo'] ) . '" rel="noopener">' . esc_html__( 'progetto open hardware', 'ees' ) . '</a>',
		esc_html( $s['license'] ),
		esc_html( date_i18n( 'j F Y', strtotime( $s['modified'] ) ) )
	);
}
