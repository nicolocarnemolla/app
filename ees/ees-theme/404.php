<?php
/**
 * 404: circuito interrotto. Offre le tre strade principali.
 *
 * @package EES
 */

get_header();
?>
<section class="page-hero page-hero--404" aria-labelledby="page-title">
	<svg class="page-hero__trace" viewBox="0 0 1200 200" preserveAspectRatio="none" aria-hidden="true" focusable="false" data-circuit>
		<path class="draw" d="M0 120H460L500 80H560"/><path class="draw" d="M640 80H700L740 120H1200"/>
		<circle cx="560" cy="80" r="6"/><circle cx="640" cy="80" r="6"/>
	</svg>
	<div class="container page-hero__inner">
		<div class="page-hero__copy">
			<p class="eyebrow"><?php esc_html_e( 'Errore 404', 'ees' ); ?></p>
			<h1 class="page-hero__title" id="page-title"><?php esc_html_e( 'Questa traccia è interrotta.', 'ees' ); ?></h1>
			<p class="page-hero__text"><?php esc_html_e( 'La pagina non esiste o è stata spostata. Riparti da qui:', 'ees' ); ?></p>
			<div class="hero__actions">
				<?php echo ees_button( ees_mod( 'cta_label' ), ees_quote_url(), 'primary' ); // phpcs:ignore ?>
				<?php echo ees_button( __( 'Torna alla home', 'ees' ), home_url( '/' ), 'ghost', array( 'icon' => '' ) ); // phpcs:ignore ?>
			</div>
			<?php get_search_form(); ?>
		</div>
	</div>
</section>
<?php
get_footer();
