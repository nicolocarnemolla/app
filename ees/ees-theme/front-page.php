<?php
/**
 * Home. Ordine delle sezioni pensato per il percorso B2B:
 * messaggio + azione → fiducia → "fa al caso mio?" → come lavoriamo → prove → contatto.
 *
 * @package EES
 */

get_header();

$ees_trust = array_filter( array_map( 'trim', explode( "\n", (string) ees_mod( 'trust' ) ) ) );
$ees_sec   = ees_mod( 'secondary_label' ) && ees_mod( 'secondary_file' );
?>

<div class="pcb-stage theme-dark" data-pcb-stage>
<section class="hero" aria-labelledby="hero-title" data-hero>
	<div class="container hero__inner">
		<p class="eyebrow hero__eyebrow"><?php echo esc_html( ees_mod( 'hero_eyebrow' ) ); ?></p>
		<h1 class="hero__title" id="hero-title"><?php echo esc_html( ees_mod( 'hero_title' ) ); ?></h1>
		<p class="hero__text"><?php echo esc_html( ees_mod( 'hero_text' ) ); ?></p>
		<div class="hero__actions">
			<?php echo ees_button( ees_mod( 'cta_label' ), ees_quote_url(), 'primary', array( 'class' => 'btn--lg' ) ); // phpcs:ignore ?>
			<?php if ( $ees_sec ) : ?>
				<?php echo ees_button( ees_mod( 'secondary_label' ), ees_mod( 'secondary_file' ), 'ghost', array( 'icon' => 'download', 'download' => true ) ); // phpcs:ignore ?>
			<?php endif; ?>
		</div>
		<?php if ( $ees_trust ) : ?>
			<ul class="trust" role="list" aria-label="<?php esc_attr_e( 'Certificazioni e numeri chiave', 'ees' ); ?>">
				<?php foreach ( $ees_trust as $ees_item ) : ?>
					<li class="trust__item"><?php echo esc_html( $ees_item ); ?></li>
				<?php endforeach; ?>
			</ul>
		<?php endif; ?>
	</div>
	<a class="hero__scroll" href="#dentro-la-scheda"><span class="screen-reader-text"><?php esc_html_e( 'Vai a: dentro la scheda', 'ees' ); ?></span><span aria-hidden="true"></span></a>
</section>

<?php get_template_part( 'template-parts/pcb-viewer' ); ?>
<?php get_template_part( 'template-parts/stack-story' ); ?>
</div>

<section class="section section--light clients-band" id="clienti" aria-labelledby="clients-title">
	<div class="container">
		<h2 class="clients-band__title" id="clients-title"><?php echo esc_html( ees_mod( 'clients_title' ) ); ?></h2>
		<?php echo ees_render_clients(); // phpcs:ignore ?>
	</div>
</section>

<section class="section" id="settori" aria-labelledby="sectors-title">
	<div class="container">
		<header class="section-head" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'sectors_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="sectors-title"><?php echo esc_html( ees_mod( 'sectors_title' ) ); ?></h2>
			<p class="section-head__text"><?php echo esc_html( ees_mod( 'sectors_text' ) ); ?></p>
		</header>
		<?php echo ees_render_sectors(); // phpcs:ignore ?>
	</div>
</section>

<section class="section section--grid" id="servizi" aria-labelledby="services-title">
	<div class="container">
		<header class="section-head" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'services_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="services-title"><?php echo esc_html( ees_mod( 'services_title' ) ); ?></h2>
			<p class="section-head__text"><?php echo esc_html( ees_mod( 'services_text' ) ); ?></p>
		</header>
		<?php echo ees_render_services(); // phpcs:ignore ?>
	</div>
</section>

<section class="section section--tight" aria-labelledby="stats-title">
	<div class="container">
		<header class="section-head section-head--inline" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'stats_eyebrow' ) ); ?></p>
			<h2 class="section-head__title section-head__title--sm" id="stats-title"><?php echo esc_html( ees_mod( 'stats_title' ) ); ?></h2>
		</header>
		<?php echo ees_render_stats(); // phpcs:ignore ?>
	</div>
</section>

<?php $ees_people = ees_render_people(); ?>
<?php if ( $ees_people ) : ?>
<section class="section section--people" id="persone" aria-labelledby="people-title">
	<div class="container">
		<header class="section-head" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'people_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="people-title"><?php echo esc_html( ees_mod( 'people_title' ) ); ?></h2>
			<p class="section-head__text"><?php echo esc_html( ees_mod( 'people_text' ) ); ?></p>
		</header>
		<?php echo $ees_people; // phpcs:ignore WordPress.Security.EscapeOutput -- ees_render_people(). ?>
	</div>
</section>
<?php endif; ?>

<section class="section section--grid" id="qualita" aria-labelledby="quality-title">
	<div class="container split">
		<header class="section-head" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'quality_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="quality-title"><?php echo esc_html( ees_mod( 'quality_title' ) ); ?></h2>
			<p class="section-head__text"><?php echo esc_html( ees_mod( 'quality_text' ) ); ?></p>
			<?php
			$ees_quality = get_page_by_path( 'qualita-e-certificazioni' );
			if ( $ees_quality ) {
				echo '<a class="link-arrow" href="' . esc_url( get_permalink( $ees_quality ) ) . '">' . esc_html__( 'Tutte le certificazioni e i documenti', 'ees' ) . ees_icon( 'arrow' ) . '</a>'; // phpcs:ignore
			}
			?>
		</header>
		<?php echo ees_render_certifications( array( 'group' => 'system' ) ); // phpcs:ignore ?>
	</div>
</section>

<section class="section" id="tracciabilita" aria-labelledby="trace-title">
	<div class="container">
		<header class="section-head" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'trace_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="trace-title"><?php echo esc_html( ees_mod( 'trace_title' ) ); ?></h2>
			<p class="section-head__text"><?php echo esc_html( ees_mod( 'trace_text' ) ); ?></p>
		</header>
		<?php echo ees_render_timeline(); // phpcs:ignore ?>
		<?php
		$ees_trace = get_page_by_path( 'tracciabilita' );
		if ( $ees_trace ) {
			echo '<p class="section-more"><a class="link-arrow" href="' . esc_url( get_permalink( $ees_trace ) ) . '">' . esc_html__( 'Come funziona la tracciabilità EES', 'ees' ) . ees_icon( 'arrow' ) . '</a></p>'; // phpcs:ignore
		}
		?>
	</div>
</section>

<section class="section section--grid" aria-labelledby="audience-title">
	<div class="container">
		<header class="section-head" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'audience_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="audience-title"><?php echo esc_html( ees_mod( 'audience_title' ) ); ?></h2>
		</header>
		<div class="audience">
			<?php for ( $ees_i = 1; $ees_i <= 2; $ees_i++ ) : ?>
				<article class="audience__card" data-reveal style="--d:<?php echo esc_attr( ( $ees_i - 1 ) * 0.1 ); ?>">
					<svg class="audience__trace" viewBox="0 0 300 40" aria-hidden="true" focusable="false" data-circuit><path class="draw" d="M0 20H220"/><circle cx="236" cy="20" r="14"/></svg>
					<h3 class="audience__title"><?php echo esc_html( ees_mod( "aud{$ees_i}_title" ) ); ?></h3>
					<p><?php echo esc_html( ees_mod( "aud{$ees_i}_text" ) ); ?></p>
				</article>
			<?php endfor; ?>
		</div>
	</div>
</section>

<section class="section section--contact" id="contatto" aria-labelledby="contact-title">
	<div class="container contact">
		<div class="contact__intro" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'contact_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="contact-title"><?php echo esc_html( ees_mod( 'contact_title' ) ); ?></h2>
			<p class="section-head__text"><?php echo esc_html( ees_mod( 'contact_text' ) ); ?></p>
			<?php get_template_part( 'template-parts/contact-details' ); ?>
		</div>
		<div class="contact__form">
			<?php ees_render_quote_form(); ?>
		</div>
	</div>
</section>

<?php
get_footer();
