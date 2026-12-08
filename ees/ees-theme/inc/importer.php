<?php
/**
 * Importatore dei contenuti EES estratti da ees.it.
 *
 * Crea o aggiorna (per slug) pagine, menu, clienti, certificazioni e imposta
 * la home statica. Idempotente: si può rilanciare senza duplicare.
 *
 * Avvio: Aspetto › Importa contenuti EES, oppure `wp ees import`.
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/*
 * ------------------------------------------------------------------
 * Helper per scrivere markup a blocchi valido.
 * ------------------------------------------------------------------
 */

/** Paragrafo. */
function ees_b_p( $html, $class = '' ) {
	$attr = $class ? ' {"className":"' . $class . '"}' : '';
	$cls  = $class ? ' class="' . $class . '"' : '';
	return "<!-- wp:paragraph{$attr} -->\n<p{$cls}>{$html}</p>\n<!-- /wp:paragraph -->\n\n";
}

/** Titolo. */
function ees_b_h( $text, $level = 2, $class = '' ) {
	$json = array();
	if ( 2 !== $level ) {
		$json['level'] = $level;
	}
	if ( $class ) {
		$json['className'] = $class;
	}
	$attr = $json ? ' ' . wp_json_encode( $json ) : '';
	$cls  = trim( 'wp-block-heading ' . $class );
	return "<!-- wp:heading{$attr} -->\n<h{$level} class=\"{$cls}\">{$text}</h{$level}>\n<!-- /wp:heading -->\n\n";
}

/** Elenco puntato. */
function ees_b_list( array $items, $class = '' ) {
	$attr = $class ? ' {"className":"' . $class . '"}' : '';
	$out  = "<!-- wp:list{$attr} -->\n<ul class=\"" . trim( 'wp-block-list ' . $class ) . "\">";
	foreach ( $items as $item ) {
		$out .= "<!-- wp:list-item -->\n<li>{$item}</li>\n<!-- /wp:list-item -->";
	}
	return $out . "</ul>\n<!-- /wp:list -->\n\n";
}

/** Blocco espandibile (dettagli tecnici, FAQ). */
function ees_b_details( $summary, $inner ) {
	return "<!-- wp:details -->\n<details class=\"wp-block-details\"><summary>{$summary}</summary>{$inner}</details>\n<!-- /wp:details -->\n\n";
}

/** Gruppo con classe. */
function ees_b_group( $inner, $class ) {
	return "<!-- wp:group {\"className\":\"{$class}\"} -->\n<div class=\"wp-block-group {$class}\">{$inner}</div>\n<!-- /wp:group -->\n\n";
}

/** Colonne. */
function ees_b_columns( array $cols, $class = '' ) {
	$attr = $class ? ' {"className":"' . $class . '"}' : '';
	$out  = "<!-- wp:columns{$attr} -->\n<div class=\"" . trim( 'wp-block-columns ' . $class ) . '">';
	foreach ( $cols as $col ) {
		$out .= "<!-- wp:column -->\n<div class=\"wp-block-column\">{$col}</div>\n<!-- /wp:column -->";
	}
	return $out . "</div>\n<!-- /wp:columns -->\n\n";
}

/** Citazione evidenziata. */
function ees_b_quote( $text ) {
	return "<!-- wp:pullquote -->\n<figure class=\"wp-block-pullquote\"><blockquote><p>{$text}</p></blockquote></figure>\n<!-- /wp:pullquote -->\n\n";
}

/** Shortcode. */
function ees_b_sc( $code ) {
	return "<!-- wp:shortcode -->\n{$code}\n<!-- /wp:shortcode -->\n\n";
}

/** Card (titolo + testo) da usare dentro ees_b_columns. */
function ees_b_card( $title, $text ) {
	return ees_b_group( ees_b_h( $title, 3 ) . ees_b_p( $text ), 'ees-card' );
}

/*
 * ------------------------------------------------------------------
 * Import.
 * ------------------------------------------------------------------
 */

/**
 * Esegue l'import completo.
 *
 * @return array Log delle operazioni.
 */
function ees_import_content() {
	require_once EES_DIR . '/inc/demo/content.php';
	require_once ABSPATH . 'wp-admin/includes/media.php';
	require_once ABSPATH . 'wp-admin/includes/file.php';
	require_once ABSPATH . 'wp-admin/includes/image.php';

	$log   = array();
	$ids   = array();
	$pages = ees_demo_pages();

	foreach ( $pages as $slug => $page ) {
		$parent_id = ! empty( $page['parent'] ) ? ( $ids[ $page['parent'] ] ?? 0 ) : 0;
		$found     = get_posts(
			array(
				'post_type'   => 'page',
				'name'        => $slug,
				// Stati espliciti: con 'any' le bozze (es. la Privacy Policy di default) non vengono trovate da WP-CLI.
				'post_status' => array( 'publish', 'draft', 'pending', 'private', 'future' ),
				'numberposts' => 1,
			)
		);
		$existing  = $found ? $found[0] : null;
		$args = array(
			'post_type'    => 'page',
			'post_status'  => 'publish',
			'post_title'   => $page['title'],
			'post_name'    => $slug,
			'post_parent'  => $parent_id,
			'post_excerpt' => $page['excerpt'] ?? '',
			'post_content' => $page['content'] ?? '',
			'menu_order'   => $page['order'] ?? 0,
		);
		if ( $existing ) {
			$args['ID'] = $existing->ID;
			$id         = wp_update_post( wp_slash( $args ), true );
			$log[]      = "Aggiornata pagina: {$page['title']}";
		} else {
			$id    = wp_insert_post( wp_slash( $args ), true );
			$log[] = "Creata pagina: {$page['title']}";
		}
		if ( is_wp_error( $id ) ) {
			$log[] = 'Errore: ' . $id->get_error_message();
			continue;
		}
		$ids[ $slug ] = $id;
		foreach ( array( 'heading', 'eyebrow', 'secondary_label', 'secondary_url' ) as $meta ) {
			update_post_meta( $id, '_ees_' . $meta, $page[ $meta ] ?? '' );
		}
		if ( ! empty( $page['image'] ) ) {
			$att = ees_import_image( $page['image'], $page['image_alt'] ?? $page['title'] );
			if ( $att ) {
				set_post_thumbnail( $id, $att );
			}
		}
	}

	// Home statica.
	if ( isset( $ids['home'] ) ) {
		update_option( 'show_on_front', 'page' );
		update_option( 'page_on_front', $ids['home'] );
	}
	if ( isset( $ids['contatti'] ) ) {
		set_theme_mod( 'ees_cta_page', $ids['contatti'] );
	}
	if ( isset( $ids['privacy-policy'] ) ) {
		update_option( 'wp_page_for_privacy_policy', $ids['privacy-policy'] );
	}

	// Clienti.
	foreach ( ees_demo_clients() as $order => $client ) {
		$found = get_posts( array( 'post_type' => 'ees_client', 'title' => $client[0], 'post_status' => 'any', 'numberposts' => 1 ) );
		$id    = $found ? $found[0]->ID : wp_insert_post( array( 'post_type' => 'ees_client', 'post_status' => 'publish', 'post_title' => $client[0], 'menu_order' => $order ) );
		if ( ! has_post_thumbnail( $id ) ) {
			$att = ees_import_image( 'clients/' . $client[1] . '.webp', 'Logo ' . $client[0] );
			if ( $att ) {
				set_post_thumbnail( $id, $att );
			}
		}
	}
	$log[] = 'Clienti importati: ' . count( ees_demo_clients() );

	// Certificazioni.
	foreach ( ees_demo_certs() as $order => $cert ) {
		$found = get_posts( array( 'post_type' => 'ees_cert', 'title' => $cert['title'], 'post_status' => 'any', 'numberposts' => 1 ) );
		$args  = array(
			'post_type'    => 'ees_cert',
			'post_status'  => 'publish',
			'post_title'   => $cert['title'],
			'post_excerpt' => $cert['text'],
			'menu_order'   => $order,
		);
		if ( $found ) {
			$args['ID'] = $found[0]->ID;
		}
		$id = $found ? wp_update_post( $args ) : wp_insert_post( $args );
		update_post_meta( $id, '_ees_pdf', $cert['pdf'] );
		update_post_meta( $id, '_ees_group', $cert['group'] );
	}
	$log[] = 'Certificazioni importate: ' . count( ees_demo_certs() );

	// Menu.
	ees_import_menus( $ids );
	$log[] = 'Menu creati e assegnati (principale, footer, legale).';

	update_option( 'ees_imported', EES_VERSION );
	return $log;
}

/**
 * Importa un'immagine del tema nella Libreria media (una sola volta).
 *
 * @param string $rel Percorso relativo a assets/img.
 * @param string $alt Testo alternativo.
 * @return int Id allegato.
 */
function ees_import_image( $rel, $alt ) {
	$existing = get_posts(
		array(
			'post_type'   => 'attachment',
			'meta_key'    => '_ees_source', // phpcs:ignore WordPress.DB.SlowDBQuery
			'meta_value'  => $rel, // phpcs:ignore WordPress.DB.SlowDBQuery
			'numberposts' => 1,
			'fields'      => 'ids',
		)
	);
	if ( $existing ) {
		return (int) $existing[0];
	}
	$src = EES_DIR . '/assets/img/' . $rel;
	if ( ! file_exists( $src ) ) {
		return 0;
	}
	$tmp = wp_tempnam( basename( $src ) );
	copy( $src, $tmp );
	$id = media_handle_sideload( array( 'name' => basename( $src ), 'tmp_name' => $tmp ), 0, $alt );
	if ( is_wp_error( $id ) ) {
		wp_delete_file( $tmp );
		return 0;
	}
	update_post_meta( $id, '_wp_attachment_image_alt', $alt );
	update_post_meta( $id, '_ees_source', $rel );
	return (int) $id;
}

/**
 * Crea i menu e li assegna alle posizioni.
 *
 * @param array $ids Id pagine per slug.
 */
function ees_import_menus( $ids ) {
	$locations = get_theme_mod( 'nav_menu_locations', array() );
	foreach ( ees_demo_menus() as $location => $menu ) {
		$obj = wp_get_nav_menu_object( $menu['name'] );
		if ( $obj ) {
			foreach ( wp_get_nav_menu_items( $obj->term_id ) as $old ) {
				wp_delete_post( $old->ID, true );
			}
			$menu_id = $obj->term_id;
		} else {
			$menu_id = wp_create_nav_menu( $menu['name'] );
		}
		foreach ( $menu['items'] as $item ) {
			ees_add_menu_item( $menu_id, $item, 0, $ids );
		}
		$locations[ $location ] = $menu_id;
	}
	set_theme_mod( 'nav_menu_locations', $locations );
}

/**
 * Aggiunge una voce (e i figli) a un menu.
 *
 * @param int   $menu_id Menu.
 * @param array $item    Voce: page|url, title, children.
 * @param int   $parent  Voce genitore.
 * @param array $ids     Id pagine.
 */
function ees_add_menu_item( $menu_id, $item, $parent, $ids ) {
	$args = array(
		'menu-item-status'      => 'publish',
		'menu-item-parent-id'   => $parent,
		'menu-item-title'       => $item['title'] ?? '',
		'menu-item-description' => $item['description'] ?? '',
	);
	if ( isset( $item['page'] ) ) {
		if ( empty( $ids[ $item['page'] ] ) ) {
			return;
		}
		$args['menu-item-object-id'] = $ids[ $item['page'] ];
		$args['menu-item-object']    = 'page';
		$args['menu-item-type']      = 'post_type';
		if ( empty( $args['menu-item-title'] ) ) {
			$args['menu-item-title'] = get_the_title( $ids[ $item['page'] ] );
		}
	} else {
		$args['menu-item-url']  = $item['url'];
		$args['menu-item-type'] = 'custom';
	}
	$id = wp_update_nav_menu_item( $menu_id, 0, $args );
	foreach ( $item['children'] ?? array() as $child ) {
		ees_add_menu_item( $menu_id, $child, $id, $ids );
	}
}

/*
 * ------------------------------------------------------------------
 * Interfaccia admin e WP-CLI.
 * ------------------------------------------------------------------
 */
add_action(
	'admin_menu',
	function () {
		add_theme_page( __( 'Importa contenuti EES', 'ees' ), __( 'Importa contenuti EES', 'ees' ), 'manage_options', 'ees-import', 'ees_import_page' );
	}
);

/**
 * Pagina admin dell'import.
 */
function ees_import_page() {
	$log = array();
	if ( isset( $_POST['ees_do_import'] ) && check_admin_referer( 'ees_import' ) && current_user_can( 'manage_options' ) ) {
		$log = ees_import_content();
	}
	echo '<div class="wrap"><h1>' . esc_html__( 'Importa contenuti EES', 'ees' ) . '</h1>';
	echo '<p>' . esc_html__( 'Crea o aggiorna (per slug) le pagine, i menu, i clienti e le certificazioni con i testi estratti da ees.it. Le pagine esistenti con lo stesso slug vengono sovrascritte.', 'ees' ) . '</p>';
	if ( $log ) {
		echo '<div class="notice notice-success"><ul>';
		foreach ( $log as $line ) {
			echo '<li>' . esc_html( $line ) . '</li>';
		}
		echo '</ul></div>';
	}
	echo '<form method="post">';
	wp_nonce_field( 'ees_import' );
	submit_button( __( 'Importa contenuti', 'ees' ), 'primary', 'ees_do_import' );
	echo '</form></div>';
}

add_action(
	'admin_notices',
	function () {
		if ( get_option( 'ees_imported' ) || ! current_user_can( 'manage_options' ) ) {
			return;
		}
		$screen = get_current_screen();
		if ( $screen && 'appearance_page_ees-import' === $screen->id ) {
			return;
		}
		printf(
			'<div class="notice notice-info"><p>%s <a class="button button-primary" href="%s">%s</a></p></div>',
			esc_html__( 'Tema EES attivo. Vuoi creare pagine, menu e contenuti a partire dal sito attuale?', 'ees' ),
			esc_url( admin_url( 'themes.php?page=ees-import' ) ),
			esc_html__( 'Importa contenuti EES', 'ees' )
		);
	}
);

if ( defined( 'WP_CLI' ) && WP_CLI ) {
	WP_CLI::add_command(
		'ees import',
		function () {
			foreach ( ees_import_content() as $line ) {
				WP_CLI::log( $line );
			}
			WP_CLI::success( 'Contenuti EES importati.' );
		}
	);
}
