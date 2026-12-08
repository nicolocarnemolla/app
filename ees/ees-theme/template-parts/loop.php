<?php
/**
 * Elenco articoli con paginazione.
 *
 * @package EES
 */

?>
<div class="page-content">
	<div class="container">
		<?php if ( have_posts() ) : ?>
			<div class="post-grid">
				<?php
				while ( have_posts() ) :
					the_post();
					get_template_part( 'template-parts/content-card' );
				endwhile;
				?>
			</div>
			<?php
			the_posts_pagination(
				array(
					'mid_size'           => 1,
					'prev_text'          => esc_html__( 'Precedenti', 'ees' ),
					'next_text'          => esc_html__( 'Successivi', 'ees' ),
					'screen_reader_text' => esc_html__( 'Navigazione articoli', 'ees' ),
				)
			);
			?>
		<?php else : ?>
			<p class="empty-state"><?php esc_html_e( 'Nessun contenuto trovato.', 'ees' ); ?></p>
			<?php get_search_form(); ?>
		<?php endif; ?>
	</div>
</div>
