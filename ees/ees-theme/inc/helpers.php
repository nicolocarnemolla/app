<?php
/**
 * Funzioni di utilità condivise dai template.
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * Valore del Customizer con default centralizzato (vedi ees_defaults()).
 *
 * @param string $key Chiave senza prefisso.
 * @return mixed
 */
function ees_mod( $key ) {
	$defaults = ees_defaults();
	return get_theme_mod( 'ees_' . $key, $defaults[ $key ] ?? '' );
}

/**
 * URL della pagina "Contatti / Richiedi preventivo".
 */
function ees_quote_url() {
	$page_id = (int) ees_mod( 'cta_page' );
	if ( $page_id && get_post_status( $page_id ) === 'publish' ) {
		return get_permalink( $page_id );
	}
	$page = get_page_by_path( 'contatti' );
	return $page ? get_permalink( $page ) : home_url( '/contatti/' );
}

/**
 * URL di un'immagine del tema.
 *
 * @param string $path Percorso relativo a assets/img.
 */
function ees_img( $path ) {
	return EES_URI . '/assets/img/' . ltrim( $path, '/' );
}

/**
 * Icona SVG inline (set minimo, tratto 1.5px, coerente con le tracce del circuito).
 *
 * @param string $name  Nome icona.
 * @param string $class Classe extra.
 */
function ees_icon( $name, $class = '' ) {
	$paths = array(
		'arrow'    => '<path d="M4 12h15M13 6l6 6-6 6"/>',
		'download' => '<path d="M12 4v11M7 10l5 5 5-5M5 20h14"/>',
		'phone'    => '<path d="M6.6 3.5h3l1.6 4.2-2 1.4a11 11 0 0 0 5.7 5.7l1.4-2 4.2 1.6v3a2 2 0 0 1-2.2 2A17 17 0 0 1 4.5 5.7 2 2 0 0 1 6.6 3.5Z"/>',
		'mail'     => '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m4 7 8 6 8-6"/>',
		'pin'      => '<path d="M12 21s-6.5-6-6.5-11a6.5 6.5 0 0 1 13 0c0 5-6.5 11-6.5 11Z"/><circle cx="12" cy="10" r="2.2"/>',
		'plus'     => '<path d="M12 5v14M5 12h14"/>',
		'check'    => '<path d="m5 12.5 4.5 4.5L19 7.5"/>',
		'alert'    => '<circle cx="12" cy="12" r="9"/><path d="M12 7.5v5.5M12 16.5v.01"/>',
		'file'     => '<path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8l-5-5Z"/><path d="M14 3v5h5"/>',
		'linkedin' => '<rect x="3" y="3" width="18" height="18" rx="3"/><path d="M8 10.5V16M8 7.5v.01M11.5 16v-3.2a2 2 0 0 1 4 0V16M11.5 10.5V16"/>',
		'chip'     => '<rect x="7" y="7" width="10" height="10" rx="1.5"/><path d="M10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4"/>',
	);
	if ( ! isset( $paths[ $name ] ) ) {
		return '';
	}
	return sprintf(
		'<svg class="icon icon--%1$s %2$s" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">%3$s</svg>',
		esc_attr( $name ),
		esc_attr( $class ),
		$paths[ $name ] // Markup statico definito sopra.
	);
}

/**
 * Bottone/link coerente con il design system.
 *
 * @param string $label   Testo.
 * @param string $url     URL.
 * @param string $variant primary|secondary|ghost.
 * @param array  $attrs   Attributi extra (es. download, icon).
 */
function ees_button( $label, $url, $variant = 'primary', $attrs = array() ) {
	$icon  = $attrs['icon'] ?? ( 'primary' === $variant ? 'arrow' : '' );
	$extra = '';
	foreach ( $attrs as $k => $v ) {
		if ( 'icon' === $k || 'class' === $k ) {
			continue;
		}
		$extra .= ' ' . esc_attr( $k ) . ( true === $v ? '' : '="' . esc_attr( $v ) . '"' );
	}
	return sprintf(
		'<a class="btn btn--%1$s %2$s" href="%3$s"%4$s><span>%5$s</span>%6$s</a>',
		esc_attr( $variant ),
		esc_attr( $attrs['class'] ?? '' ),
		esc_url( $url ),
		$extra,
		esc_html( $label ),
		$icon ? ees_icon( $icon ) : ''
	);
}

/**
 * Pagine figlie di una pagina identificata dallo slug.
 *
 * @param string $parent_slug Slug genitore.
 * @return WP_Post[]
 */
function ees_child_pages( $parent_slug ) {
	$parent = get_page_by_path( $parent_slug );
	if ( ! $parent ) {
		return array();
	}
	return get_pages(
		array(
			'parent'      => $parent->ID,
			'sort_column' => 'menu_order,post_title',
		)
	);
}

/**
 * True se il sito ha un logo per sfondi scuri caricato.
 */
function ees_dark_logo_id() {
	return (int) ees_mod( 'logo_dark' );
}

/**
 * Markup del logo. Il logo non viene mai ricolorato: se manca la versione
 * per sfondi scuri, il logo blu ufficiale è posato su una piastrina bianca.
 *
 * @param string $context header|footer.
 */
function ees_logo( $context = 'header' ) {
	// L'header è chiaro (come ees.it): logo blu senza piastrina. Il footer è scuro.
	$on_dark = 'header' !== $context;
	$dark    = $on_dark ? ees_dark_logo_id() : 0;
	$name    = get_bloginfo( 'name' );
	$label = sprintf( /* translators: %s: nome del sito */ __( '%s, torna alla home', 'ees' ), $name );

	if ( $dark ) {
		$img = wp_get_attachment_image( $dark, 'medium', false, array( 'class' => 'logo__img', 'alt' => $name ) );
		$cls = 'logo logo--dark';
	} elseif ( has_custom_logo() ) {
		$img = wp_get_attachment_image( get_theme_mod( 'custom_logo' ), 'medium', false, array( 'class' => 'logo__img', 'alt' => $name ) );
		$cls = $on_dark ? 'logo logo--plate' : 'logo';
	} else {
		$img = sprintf(
			'<img class="logo__img" src="%s" width="346" height="108" alt="%s">',
			esc_url( ees_img( 'brand/EES-logo-blu.png' ) ),
			esc_attr( $name )
		);
		$cls = $on_dark ? 'logo logo--plate' : 'logo';
	}
	printf(
		'<a class="%1$s logo--%2$s" href="%3$s" aria-label="%4$s">%5$s</a>',
		esc_attr( $cls ),
		esc_attr( $context ),
		esc_url( home_url( '/' ) ),
		esc_attr( $label ),
		$img // Generato da wp_get_attachment_image o sopra con escaping.
	);
}
