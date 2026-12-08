<?php
/**
 * Fallback generale e pagina articoli.
 *
 * @package EES
 */

get_header();
?>
<header class="page-hero">
	<div class="container page-hero__inner">
		<div class="page-hero__copy">
			<h1 class="page-hero__title" id="page-title"><?php echo is_home() && get_option( 'page_for_posts' ) ? esc_html( get_the_title( get_option( 'page_for_posts' ) ) ) : esc_html__( 'Notizie', 'ees' ); ?></h1>
		</div>
	</div>
</header>
<?php get_template_part( 'template-parts/loop' ); ?>
<?php
get_footer();
