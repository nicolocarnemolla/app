<?php
/**
 * Header: logo a sinistra, CTA sempre visibile, pulsante Menu che apre
 * l'overlay "mappa di circuito".
 *
 * @package EES
 */

?><!doctype html>
<html <?php language_attributes(); ?> class="no-js">
<head>
	<meta charset="<?php bloginfo( 'charset' ); ?>">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<?php wp_head(); ?>
</head>
<body <?php body_class(); ?>>
<?php wp_body_open(); ?>
<a class="skip-link" href="#main"><?php esc_html_e( 'Vai al contenuto', 'ees' ); ?></a>

<header class="site-header" data-header>
	<div class="site-header__inner container">
		<div class="site-header__brand"><?php ees_logo( 'header' ); ?></div>
		<div class="site-header__actions">
			<?php echo ees_button( ees_mod( 'cta_label' ), ees_quote_url(), 'primary', array( 'class' => 'site-header__cta', 'icon' => '' ) ); // phpcs:ignore ?>
			<button type="button" class="menu-toggle" aria-expanded="false" aria-controls="site-menu" data-menu-toggle>
				<span class="menu-toggle__label" data-menu-label><?php esc_html_e( 'Menu', 'ees' ); ?></span>
				<svg class="menu-toggle__icon" viewBox="0 0 32 24" width="32" height="24" aria-hidden="true" focusable="false">
					<g class="menu-toggle__lines">
						<path d="M2 5h28" pathLength="1"/>
						<path d="M2 12h28" pathLength="1"/>
						<path d="M2 19h20" pathLength="1"/>
					</g>
					<g class="menu-toggle__trace">
						<path d="M2 19h9l8-14h6" pathLength="1"/>
						<circle cx="27.5" cy="5" r="2.5"/>
					</g>
				</svg>
			</button>
		</div>
	</div>
</header>

<?php get_template_part( 'template-parts/menu-overlay' ); ?>

<main id="main" class="site-main" tabindex="-1">
