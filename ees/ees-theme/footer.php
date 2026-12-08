<?php
/**
 * Footer: recapiti, sedi, navigazione secondaria, documenti legali.
 *
 * @package EES
 */

$ees_phone_href = preg_replace( '/[^0-9+]/', '', ees_mod( 'phone' ) );
?>
</main>

<footer class="site-footer theme-dark">
	<div class="container site-footer__grid">
		<div class="site-footer__brand">
			<?php ees_logo( 'footer' ); ?>
			<p class="site-footer__claim"><?php esc_html_e( 'PCBA ad alta affidabilità per aerospazio, difesa, biomedicale, ferroviario, automotive e industriale. Genova, dal 1987.', 'ees' ); ?></p>
		</div>
		<div class="site-footer__col">
			<h2 class="site-footer__title"><?php esc_html_e( 'Contatti', 'ees' ); ?></h2>
			<ul class="site-footer__list" role="list">
				<li><a href="tel:<?php echo esc_attr( $ees_phone_href ); ?>"><?php echo ees_icon( 'phone' ); // phpcs:ignore ?><?php echo esc_html( ees_mod( 'phone' ) ); ?></a></li>
				<li><a href="mailto:<?php echo esc_attr( antispambot( ees_mod( 'email' ) ) ); ?>"><?php echo ees_icon( 'mail' ); // phpcs:ignore ?><?php echo esc_html( antispambot( ees_mod( 'email' ) ) ); ?></a></li>
				<?php if ( ees_mod( 'linkedin' ) ) : ?>
					<li><a href="<?php echo esc_url( ees_mod( 'linkedin' ) ); ?>" rel="noopener" target="_blank"><?php echo ees_icon( 'linkedin' ); // phpcs:ignore ?>LinkedIn<span class="screen-reader-text"> <?php esc_html_e( '(si apre in una nuova scheda)', 'ees' ); ?></span></a></li>
				<?php endif; ?>
			</ul>
		</div>
		<div class="site-footer__col">
			<h2 class="site-footer__title"><?php esc_html_e( 'Dove siamo', 'ees' ); ?></h2>
			<p class="site-footer__addr"><strong><?php esc_html_e( 'Sede', 'ees' ); ?></strong><br><?php echo nl2br( esc_html( ees_mod( 'address_legal' ) ) ); ?></p>
			<p class="site-footer__addr"><strong><?php esc_html_e( 'Produzione', 'ees' ); ?></strong><br><?php echo nl2br( esc_html( ees_mod( 'address_prod' ) ) ); ?></p>
			<a class="link-arrow" href="<?php echo esc_url( ees_mod( 'maps_url' ) ); ?>" rel="noopener" target="_blank"><?php esc_html_e( 'Indicazioni', 'ees' ); ?><?php echo ees_icon( 'arrow' ); // phpcs:ignore ?><span class="screen-reader-text"> <?php esc_html_e( '(si apre in una nuova scheda)', 'ees' ); ?></span></a>
		</div>
		<nav class="site-footer__col" aria-label="<?php esc_attr_e( 'Esplora', 'ees' ); ?>">
			<h2 class="site-footer__title"><?php esc_html_e( 'Esplora', 'ees' ); ?></h2>
			<?php
			wp_nav_menu(
				array(
					'theme_location' => 'footer',
					'container'      => false,
					'menu_class'     => 'site-footer__list',
					'depth'          => 1,
					'fallback_cb'    => false,
				)
			);
			?>
		</nav>
		<?php if ( is_active_sidebar( 'footer-extra' ) ) : ?>
			<div class="site-footer__col"><?php dynamic_sidebar( 'footer-extra' ); ?></div>
		<?php endif; ?>
	</div>
	<div class="container site-footer__bottom">
		<p>&copy; <?php echo esc_html( gmdate( 'Y' ) . ' ' . ees_mod( 'company' ) ); ?> · <?php esc_html_e( 'P.IVA', 'ees' ); ?> <?php echo esc_html( ees_mod( 'vat' ) ); ?></p>
		<nav aria-label="<?php esc_attr_e( 'Documenti legali', 'ees' ); ?>">
			<?php
			wp_nav_menu(
				array(
					'theme_location' => 'legal',
					'container'      => false,
					'menu_class'     => 'site-footer__legal',
					'depth'          => 1,
					'fallback_cb'    => false,
				)
			);
			?>
		</nav>
		<?php $ees_credit = ees_pcb_credit(); ?>
		<?php if ( $ees_credit ) : ?>
			<p class="site-footer__credit"><?php echo wp_kses( $ees_credit, array( 'a' => array( 'href' => array(), 'rel' => array() ) ) ); ?></p>
		<?php endif; ?>
	</div>
</footer>

<div class="mobile-cta" data-mobile-cta>
	<?php echo ees_button( ees_mod( 'cta_label' ), ees_quote_url(), 'primary', array( 'class' => 'btn--block' ) ); // phpcs:ignore ?>
	<a class="mobile-cta__call" href="tel:<?php echo esc_attr( $ees_phone_href ); ?>"><?php echo ees_icon( 'phone' ); // phpcs:ignore ?><span class="screen-reader-text"><?php esc_html_e( 'Chiama EES', 'ees' ); ?></span></a>
</div>

<?php wp_footer(); ?>
</body>
</html>
