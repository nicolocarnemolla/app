<?php
/**
 * Articolo singolo.
 *
 * @package EES
 */

get_header();

while ( have_posts() ) :
	the_post();
	?>
	<article <?php post_class( 'single' ); ?>>
		<header class="page-hero">
			<div class="container page-hero__inner">
				<div class="page-hero__copy">
					<p class="eyebrow"><time datetime="<?php echo esc_attr( get_the_date( 'c' ) ); ?>"><?php echo esc_html( get_the_date() ); ?></time></p>
					<h1 class="page-hero__title" id="page-title"><?php the_title(); ?></h1>
					<?php if ( has_excerpt() ) : ?>
						<p class="page-hero__text"><?php echo esc_html( get_the_excerpt() ); ?></p>
					<?php endif; ?>
				</div>
			</div>
		</header>
		<div class="page-content">
			<div class="container entry">
				<?php if ( has_post_thumbnail() ) : ?>
					<figure class="entry__cover"><?php the_post_thumbnail( 'large' ); ?></figure>
				<?php endif; ?>
				<?php the_content(); ?>
				<?php the_tags( '<p class="entry__tags">', ' ', '</p>' ); ?>
			</div>
		</div>
		<nav class="container post-nav" aria-label="<?php esc_attr_e( 'Articoli', 'ees' ); ?>">
			<?php
			the_post_navigation(
				array(
					'prev_text' => '<span class="post-nav__label">' . esc_html__( 'Precedente', 'ees' ) . '</span> %title',
					'next_text' => '<span class="post-nav__label">' . esc_html__( 'Successivo', 'ees' ) . '</span> %title',
				)
			);
			?>
		</nav>
	</article>
	<?php
endwhile;

echo ees_render_cta(); // phpcs:ignore
get_footer();
