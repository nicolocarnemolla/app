<?php
/**
 * SEO di base: meta description, Open Graph, Twitter card, schema Organization.
 * Si disattiva se è attivo un plugin SEO (Yoast, Rank Math, SEOPress, AIOSEO).
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * True se un plugin SEO gestisce già i meta.
 */
function ees_seo_plugin_active() {
	return defined( 'WPSEO_VERSION' ) || defined( 'RANK_MATH_VERSION' ) || defined( 'SEOPRESS_VERSION' ) || defined( 'AIOSEO_VERSION' );
}

add_filter(
	'document_title_separator',
	function () {
		return '|';
	}
);

/**
 * Descrizione della pagina corrente.
 */
function ees_meta_description() {
	if ( is_front_page() ) {
		return ees_mod( 'hero_text' );
	}
	if ( is_singular() ) {
		$post = get_queried_object();
		if ( has_excerpt( $post ) ) {
			return wp_strip_all_tags( get_the_excerpt( $post ) );
		}
		return wp_trim_words( wp_strip_all_tags( strip_shortcodes( $post->post_content ) ), 28, '…' );
	}
	if ( is_archive() ) {
		return wp_strip_all_tags( get_the_archive_description() );
	}
	return get_bloginfo( 'description' );
}

add_action(
	'wp_head',
	function () {
		if ( ees_seo_plugin_active() ) {
			return;
		}
		$desc  = trim( (string) ees_meta_description() );
		$title = wp_get_document_title();
		$url   = is_singular() ? get_permalink() : home_url( add_query_arg( array() ) );
		$image = '';
		if ( is_singular() && has_post_thumbnail() ) {
			$image = get_the_post_thumbnail_url( null, 'large' );
		}
		if ( ! $image ) {
			$image = ees_img( 'brand/og-ees.png' );
		}

		if ( $desc ) {
			printf( '<meta name="description" content="%s">' . "\n", esc_attr( $desc ) );
		}
		$og = array(
			'og:locale'      => get_locale(),
			'og:type'        => is_singular( 'post' ) ? 'article' : 'website',
			'og:site_name'   => get_bloginfo( 'name' ),
			'og:title'       => $title,
			'og:description' => $desc,
			'og:url'         => $url,
			'og:image'       => $image,
		);
		foreach ( $og as $prop => $content ) {
			if ( $content ) {
				printf( '<meta property="%s" content="%s">' . "\n", esc_attr( $prop ), esc_attr( $content ) );
			}
		}
		echo '<meta name="twitter:card" content="summary_large_image">' . "\n";
		if ( is_singular() ) {
			printf( '<link rel="canonical" href="%s">' . "\n", esc_url( get_permalink() ) );
		}
	},
	5
);

/* WordPress stampa già il canonical sui singoli: evitiamo il doppione. */
add_action(
	'wp',
	function () {
		if ( ! ees_seo_plugin_active() ) {
			remove_action( 'wp_head', 'rel_canonical' );
		}
	}
);

/* Schema.org Organization (sempre, anche con plugin SEO: dati specifici del tema). */
add_action(
	'wp_footer',
	function () {
		if ( ! is_front_page() ) {
			return;
		}
		$addr = static function ( $text ) {
			$lines = array_map( 'trim', explode( "\n", (string) $text ) );
			preg_match( '/(\d{5})/', $lines[0] ?? '', $cap );
			return array(
				'@type'           => 'PostalAddress',
				'streetAddress'   => trim( preg_replace( '/,?\s*\d{5}$/', '', $lines[0] ?? '' ) ),
				'postalCode'      => $cap[1] ?? '',
				'addressLocality' => 'Genova',
				'addressRegion'   => 'GE',
				'addressCountry'  => 'IT',
			);
		};
		$logo = has_custom_logo() ? wp_get_attachment_image_url( get_theme_mod( 'custom_logo' ), 'full' ) : ees_img( 'brand/EES-logo-blu.png' );
		$data = array(
			'@context'     => 'https://schema.org',
			'@type'        => 'Organization',
			'name'         => ees_mod( 'company' ),
			'alternateName'=> 'EES - Electronic Engineering Service',
			'url'          => home_url( '/' ),
			'logo'         => $logo,
			'foundingDate' => '1987',
			'telephone'    => ees_mod( 'phone' ),
			'email'        => ees_mod( 'email' ),
			'vatID'        => 'IT' . ees_mod( 'vat' ),
			'address'      => $addr( ees_mod( 'address_legal' ) ),
			'sameAs'       => array_values( array_filter( array( ees_mod( 'linkedin' ) ) ) ),
			'description'  => ees_mod( 'hero_text' ),
		);
		echo '<script type="application/ld+json">' . wp_json_encode( $data, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE ) . '</script>' . "\n";
	}
);
