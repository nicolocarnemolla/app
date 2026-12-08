<?php
/**
 * Pagina generica: hero + contenuto a blocchi + fascia CTA.
 *
 * @package EES
 */

get_header();

while ( have_posts() ) :
	the_post();
	get_template_part( 'template-parts/page-hero' );
	?>
	<div class="page-content">
		<div class="container entry">
			<?php the_content(); ?>
			<?php
			wp_link_pages(
				array(
					'before' => '<nav class="page-links" aria-label="' . esc_attr__( 'Pagine', 'ees' ) . '">',
					'after'  => '</nav>',
				)
			);
			?>
		</div>
	</div>
	<?php
	if ( ! has_shortcode( get_the_content(), 'ees_form' ) && ! has_shortcode( get_the_content(), 'ees_cta' ) ) {
		echo ees_render_cta(); // phpcs:ignore
	}
endwhile;

get_footer();
