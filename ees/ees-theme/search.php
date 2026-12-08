<?php
/**
 * Risultati di ricerca.
 *
 * @package EES
 */

get_header();
?>
<header class="page-hero">
	<div class="container page-hero__inner">
		<div class="page-hero__copy">
			<p class="eyebrow"><?php esc_html_e( 'Ricerca', 'ees' ); ?></p>
			<h1 class="page-hero__title" id="page-title">
				<?php
				/* translators: %s: termine cercato */
				printf( esc_html__( 'Risultati per “%s”', 'ees' ), esc_html( get_search_query() ) );
				?>
			</h1>
			<?php get_search_form(); ?>
		</div>
	</div>
</header>
<?php get_template_part( 'template-parts/loop' ); ?>
<?php
get_footer();
