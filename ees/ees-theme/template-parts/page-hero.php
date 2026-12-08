<?php
/**
 * Hero delle pagine interne: un messaggio, una azione.
 * Sottotitolo = Riassunto della pagina; CTA secondaria solo se c'è un file.
 *
 * @package EES
 */

$ees_post      = get_post();
$ees_parent    = $ees_post->post_parent ? get_post( $ees_post->post_parent ) : null;
$ees_eyebrow   = get_post_meta( $ees_post->ID, '_ees_eyebrow', true );
$ees_eyebrow   = $ees_eyebrow ? $ees_eyebrow : ( $ees_parent ? get_the_title( $ees_parent ) : '' );
$ees_sec_label = get_post_meta( $ees_post->ID, '_ees_secondary_label', true );
$ees_sec_url   = get_post_meta( $ees_post->ID, '_ees_secondary_url', true );
$ees_is_quote  = untrailingslashit( get_permalink() ) === untrailingslashit( ees_quote_url() );
$ees_has_img   = has_post_thumbnail();
$ees_heading   = get_post_meta( $ees_post->ID, '_ees_heading', true );
if ( $ees_heading && ! get_post_meta( $ees_post->ID, '_ees_eyebrow', true ) ) {
	$ees_eyebrow = get_the_title();
}
?>
<section class="page-hero theme-dark<?php echo $ees_has_img ? ' page-hero--media' : ''; ?>" aria-labelledby="page-title">
	<svg class="page-hero__trace" viewBox="0 0 1200 200" preserveAspectRatio="none" aria-hidden="true" focusable="false" data-circuit>
		<path class="draw" d="M0 160H380L420 120H760L800 80H1200"/>
		<circle cx="800" cy="80" r="6"/>
	</svg>
	<div class="container page-hero__inner">
		<div class="page-hero__copy">
			<nav class="breadcrumb" aria-label="<?php esc_attr_e( 'Percorso', 'ees' ); ?>">
				<ol role="list">
					<li><a href="<?php echo esc_url( home_url( '/' ) ); ?>"><?php esc_html_e( 'Home', 'ees' ); ?></a></li>
					<?php if ( $ees_parent ) : ?>
						<li><a href="<?php echo esc_url( get_permalink( $ees_parent ) ); ?>"><?php echo esc_html( get_the_title( $ees_parent ) ); ?></a></li>
					<?php endif; ?>
					<li><span aria-current="page"><?php the_title(); ?></span></li>
				</ol>
			</nav>
			<?php if ( $ees_eyebrow ) : ?>
				<p class="eyebrow"><?php echo esc_html( $ees_eyebrow ); ?></p>
			<?php endif; ?>
			<h1 class="page-hero__title" id="page-title"><?php echo $ees_heading ? esc_html( $ees_heading ) : esc_html( get_the_title() ); ?></h1>
			<?php if ( has_excerpt() ) : ?>
				<p class="page-hero__text"><?php echo esc_html( get_the_excerpt() ); ?></p>
			<?php endif; ?>
			<?php if ( ! $ees_is_quote ) : ?>
				<div class="hero__actions">
					<?php echo ees_button( ees_mod( 'cta_label' ), ees_quote_url(), 'primary' ); // phpcs:ignore ?>
					<?php if ( $ees_sec_label && $ees_sec_url ) : ?>
						<?php echo ees_button( $ees_sec_label, $ees_sec_url, 'ghost', array( 'icon' => 'download', 'download' => true ) ); // phpcs:ignore ?>
					<?php endif; ?>
				</div>
			<?php endif; ?>
		</div>
		<?php if ( $ees_has_img ) : ?>
			<figure class="page-hero__media">
				<?php the_post_thumbnail( 'ees-preview', array( 'loading' => 'eager', 'fetchpriority' => 'high', 'alt' => '' ) ); ?>
			</figure>
		<?php endif; ?>
	</div>
</section>
