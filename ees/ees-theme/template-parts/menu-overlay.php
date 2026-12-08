<?php
/**
 * Overlay del menu: nodi + tracce SVG (disegnate in JS), ventaglio delle
 * sottovoci, anteprima a lato. Voci editabili da Aspetto › Menu.
 *
 * @package EES
 */

?>
<div class="menu-overlay theme-dark" id="site-menu" data-menu hidden>
	<div class="menu-overlay__bg" data-menu-backdrop></div>
	<div class="menu-overlay__inner container">
		<svg class="menu-overlay__traces" aria-hidden="true" focusable="false" data-menu-traces></svg>
		<nav class="menu-overlay__nav" aria-label="<?php esc_attr_e( 'Menu principale', 'ees' ); ?>">
			<?php
			wp_nav_menu(
				array(
					'theme_location' => 'primary',
					'container'      => false,
					'menu_class'     => 'circuit',
					'items_wrap'     => '<ul id="%1$s" class="%2$s" role="list">%3$s</ul>',
					'walker'         => new EES_Circuit_Walker(),
					'depth'          => 2,
					'fallback_cb'    => 'ees_menu_fallback',
				)
			);
			?>
		</nav>
		<aside class="menu-preview" aria-hidden="true" data-menu-preview>
			<div class="menu-preview__media">
				<img class="menu-preview__img" alt="" data-preview-img hidden>
				<svg class="menu-preview__chip" viewBox="0 0 200 200" data-preview-chip focusable="false">
					<rect x="50" y="50" width="100" height="100" rx="6"/>
					<path d="M70 50V20M100 50V10M130 50V20M70 150v30M100 150v40M130 150v30M50 70H20M50 100H10M50 130H20M150 70h30M150 100h40M150 130h30"/>
					<circle cx="100" cy="100" r="14"/>
				</svg>
			</div>
			<p class="menu-preview__title" data-preview-title></p>
			<p class="menu-preview__text" data-preview-text></p>
		</aside>
		<div class="menu-overlay__foot">
			<a href="tel:<?php echo esc_attr( preg_replace( '/[^0-9+]/', '', ees_mod( 'phone' ) ) ); ?>"><?php echo ees_icon( 'phone' ); // phpcs:ignore ?><span><?php echo esc_html( ees_mod( 'phone' ) ); ?></span></a>
			<a href="mailto:<?php echo esc_attr( antispambot( ees_mod( 'email' ) ) ); ?>"><?php echo ees_icon( 'mail' ); // phpcs:ignore ?><span><?php echo esc_html( antispambot( ees_mod( 'email' ) ) ); ?></span></a>
		</div>
	</div>
</div>
