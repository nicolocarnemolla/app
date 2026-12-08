<?php
/**
 * Setup del tema: supporti, menu, widget, dimensioni immagini, meta di pagina.
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

add_action(
	'after_setup_theme',
	function () {
		load_theme_textdomain( 'ees', EES_DIR . '/languages' );

		add_theme_support( 'title-tag' );
		add_theme_support( 'post-thumbnails' );
		add_theme_support( 'automatic-feed-links' );
		add_theme_support( 'responsive-embeds' );
		add_theme_support( 'align-wide' );
		add_theme_support( 'editor-styles' );
		add_theme_support( 'html5', array( 'search-form', 'gallery', 'caption', 'style', 'script', 'navigation-widgets' ) );
		add_theme_support(
			'custom-logo',
			array(
				'height'      => 108,
				'width'       => 346,
				'flex-height' => true,
				'flex-width'  => true,
			)
		);
		add_theme_support( 'disable-custom-colors' );
		add_theme_support( 'disable-custom-gradients' );
		add_theme_support( 'editor-gradient-presets', array() );
		add_theme_support(
			'editor-color-palette',
			array(
				array( 'name' => __( 'Blu EES', 'ees' ), 'slug' => 'blue', 'color' => '#0364fb' ),
				array( 'name' => __( 'Navy', 'ees' ), 'slug' => 'navy', 'color' => '#00055f' ),
				array( 'name' => __( 'Azzurro', 'ees' ), 'slug' => 'sky', 'color' => '#8ac8f8' ),
				array( 'name' => __( 'Bianco', 'ees' ), 'slug' => 'white', 'color' => '#ffffff' ),
				array( 'name' => __( 'Testo', 'ees' ), 'slug' => 'ink', 'color' => '#1e1e1e' ),
			)
		);
		add_editor_style( 'assets/build/editor.css' );

		register_nav_menus(
			array(
				'primary' => __( 'Menu principale (mappa di circuito)', 'ees' ),
				'footer'  => __( 'Footer: esplora', 'ees' ),
				'legal'   => __( 'Footer: documenti legali', 'ees' ),
			)
		);

		add_image_size( 'ees-card', 640, 480, true );
		add_image_size( 'ees-preview', 720, 720, true );
		add_post_type_support( 'page', 'excerpt' );
	}
);

$GLOBALS['content_width'] = 760;

add_action(
	'widgets_init',
	function () {
		$common = array(
			'before_widget' => '<div id="%1$s" class="widget %2$s">',
			'after_widget'  => '</div>',
			'before_title'  => '<h2 class="widget__title">',
			'after_title'   => '</h2>',
		);
		// Prima la barra degli articoli: WordPress assegna i widget di default alla prima area.
		register_sidebar(
			array_merge(
				$common,
				array(
					'name'        => __( 'Barra laterale articoli', 'ees' ),
					'id'          => 'sidebar-posts',
					'description' => __( 'Mostrata negli articoli e negli archivi.', 'ees' ),
				)
			)
		);
		register_sidebar(
			array_merge(
				$common,
				array(
					'name'        => __( 'Footer — colonna extra', 'ees' ),
					'id'          => 'footer-extra',
					'description' => __( 'Widget mostrati nel footer, accanto ai recapiti.', 'ees' ),
				)
			)
		);
	}
);

/*
 * Meta "Hero di pagina": occhiello e CTA secondaria opzionale (solo se esiste un file/URL).
 */
add_action(
	'init',
	function () {
		foreach ( array( '_ees_heading', '_ees_eyebrow', '_ees_secondary_label', '_ees_secondary_url' ) as $key ) {
			register_post_meta(
				'page',
				$key,
				array(
					'type'              => 'string',
					'single'            => true,
					'show_in_rest'      => true,
					'sanitize_callback' => '_ees_secondary_url' === $key ? 'esc_url_raw' : 'sanitize_text_field',
					'auth_callback'     => function () {
						return current_user_can( 'edit_pages' );
					},
				)
			);
		}
	}
);

add_action(
	'add_meta_boxes_page',
	function () {
		add_meta_box( 'ees-hero', __( 'Hero di pagina (EES)', 'ees' ), 'ees_render_hero_metabox', 'page', 'side' );
	}
);

/**
 * Meta box hero.
 *
 * @param WP_Post $post Pagina.
 */
function ees_render_hero_metabox( $post ) {
	wp_nonce_field( 'ees_hero_meta', 'ees_hero_nonce' );
	$fields = array(
		'_ees_heading'         => __( 'Titolo H1 (vuoto = titolo della pagina)', 'ees' ),
		'_ees_eyebrow'         => __( 'Occhiello (sopra il titolo)', 'ees' ),
		'_ees_secondary_label' => __( 'CTA secondaria: testo', 'ees' ),
		'_ees_secondary_url'   => __( 'CTA secondaria: URL del file', 'ees' ),
	);
	foreach ( $fields as $key => $label ) {
		printf(
			'<p><label for="%1$s"><strong>%2$s</strong></label><br><input class="widefat" type="%4$s" id="%1$s" name="%1$s" value="%3$s"></p>',
			esc_attr( $key ),
			esc_html( $label ),
			esc_attr( get_post_meta( $post->ID, $key, true ) ),
			'_ees_secondary_url' === $key ? 'url' : 'text'
		);
	}
	echo '<p class="description">' . esc_html__( 'Il sottotitolo dell\'hero è il Riassunto della pagina. La CTA primaria "Richiedi un preventivo" è sempre presente. Compila la secondaria solo se il file esiste.', 'ees' ) . '</p>';
}

add_action(
	'save_post_page',
	function ( $post_id ) {
		if ( ! isset( $_POST['ees_hero_nonce'] ) || ! wp_verify_nonce( sanitize_key( $_POST['ees_hero_nonce'] ), 'ees_hero_meta' ) ) {
			return;
		}
		if ( ! current_user_can( 'edit_page', $post_id ) ) {
			return;
		}
		update_post_meta( $post_id, '_ees_heading', sanitize_text_field( wp_unslash( $_POST['_ees_heading'] ?? '' ) ) );
		update_post_meta( $post_id, '_ees_eyebrow', sanitize_text_field( wp_unslash( $_POST['_ees_eyebrow'] ?? '' ) ) );
		update_post_meta( $post_id, '_ees_secondary_label', sanitize_text_field( wp_unslash( $_POST['_ees_secondary_label'] ?? '' ) ) );
		update_post_meta( $post_id, '_ees_secondary_url', esc_url_raw( wp_unslash( $_POST['_ees_secondary_url'] ?? '' ) ) );
	}
);

/* Classi body utili ai CSS. */
add_filter(
	'body_class',
	function ( $classes ) {
		if ( is_page() && wp_get_post_parent_id( get_the_ID() ) ) {
			$classes[] = 'is-child-page';
		}
		return $classes;
	}
);

/* Excerpt breve e pulito. */
add_filter(
	'excerpt_length',
	function () {
		return 28;
	}
);
add_filter(
	'excerpt_more',
	function () {
		return '…';
	}
);
