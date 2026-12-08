<?php
/**
 * Card articolo negli archivi.
 *
 * @package EES
 */

?>
<article <?php post_class( 'post-card' ); ?> data-reveal>
	<?php if ( has_post_thumbnail() ) : ?>
		<div class="post-card__media"><?php the_post_thumbnail( 'ees-card', array( 'loading' => 'lazy', 'alt' => '' ) ); ?></div>
	<?php endif; ?>
	<div class="post-card__body">
		<p class="post-card__meta"><time datetime="<?php echo esc_attr( get_the_date( 'c' ) ); ?>"><?php echo esc_html( get_the_date() ); ?></time></p>
		<h2 class="post-card__title"><a href="<?php the_permalink(); ?>"><?php the_title(); ?></a></h2>
		<p class="post-card__text"><?php echo esc_html( get_the_excerpt() ); ?></p>
	</div>
</article>
