<?php
/**
 * Archivi (categorie, tag, date, autori).
 *
 * @package EES
 */

get_header();
?>
<header class="page-hero">
	<div class="container page-hero__inner">
		<div class="page-hero__copy">
			<p class="eyebrow"><?php esc_html_e( 'Archivio', 'ees' ); ?></p>
			<h1 class="page-hero__title" id="page-title"><?php echo wp_kses_post( get_the_archive_title() ); ?></h1>
			<?php the_archive_description( '<div class="page-hero__text">', '</div>' ); ?>
		</div>
	</div>
</header>
<?php get_template_part( 'template-parts/loop' ); ?>
<?php
get_footer();
