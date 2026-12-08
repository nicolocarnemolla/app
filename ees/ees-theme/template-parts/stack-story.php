<?php
/**
 * "Dentro ogni scheda": la scheda dell'hero si separa nei suoi layer mentre si scorre.
 * Ogni step associa uno strato fisico a una competenza EES (vedi ees_pcb_story()).
 *
 * Su desktop la scena è il viewer sticky a destra; su mobile ogni step mostra
 * l'immagine del proprio layer.
 *
 * @package EES
 */

$ees_pcb = ees_pcb();
if ( ! $ees_pcb ) {
	return;
}
$ees_layers = $ees_pcb['layers'];
$ees_files  = array(
	'silk'       => 'layer-silk.svg',
	'mask'       => 'layer-mask.svg',
	'fcu'        => 'layer-fcu.svg',
	'core'       => 'layer-core.svg',
	'bcu'        => 'layer-bcu.svg',
);
?>
<section class="section stack-story" id="dentro-la-scheda" aria-labelledby="stack-title" data-stack-story>
	<div class="container">
		<header class="section-head stack-story__head" data-reveal>
			<p class="eyebrow"><?php echo esc_html( ees_mod( 'stack_eyebrow' ) ); ?></p>
			<h2 class="section-head__title" id="stack-title"><?php echo esc_html( ees_mod( 'stack_title' ) ); ?></h2>
			<p class="section-head__text"><?php echo esc_html( ees_mod( 'stack_text' ) ); ?></p>
		</header>
		<ol class="stack-steps" role="list">
			<?php foreach ( ees_pcb_story() as $ees_n => $ees_step ) : ?>
				<?php
				$ees_main = $ees_step['layers'][0];
				$ees_l    = $ees_layers[ $ees_main ];
				?>
				<li class="stack-step" data-stack-step data-layers="<?php echo esc_attr( implode( ' ', $ees_step['layers'] ) ); ?>">
					<div class="stack-step__body">
						<p class="stack-step__layer">
							<span class="stack-step__num"><?php echo esc_html( sprintf( '%02d', $ees_n ) ); ?></span>
							<span class="pcb-swatch pcb-swatch--<?php echo esc_attr( $ees_main ); ?>" aria-hidden="true"></span>
							<span><?php echo esc_html( $ees_l['name'] ); ?></span>
							<span class="stack-step__note"><?php echo esc_html( $ees_l['note'] ); ?></span>
						</p>
						<h3 class="stack-step__title"><?php echo esc_html( ees_mod( "stack{$ees_n}_title" ) ); ?></h3>
						<p class="stack-step__text"><?php echo esc_html( ees_mod( "stack{$ees_n}_text" ) ); ?></p>
						<a class="link-arrow" href="<?php echo esc_url( $ees_step['link'] ); ?>">
							<?php
							/* translators: %s: titolo dello step */
							printf( esc_html__( 'Approfondisci: %s', 'ees' ), esc_html( ees_mod( "stack{$ees_n}_title" ) ) );
							echo ees_icon( 'arrow' ); // phpcs:ignore
							?>
						</a>
					</div>
					<div class="stack-step__figure" aria-hidden="true">
						<img src="<?php echo esc_url( ees_pcb_url( $ees_files[ $ees_main ] ) ); ?>" alt="" width="762" height="381" loading="lazy" decoding="async">
					</div>
				</li>
			<?php endforeach; ?>
		</ol>
	</div>
</section>
