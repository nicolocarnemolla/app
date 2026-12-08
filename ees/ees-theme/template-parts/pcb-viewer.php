<?php
/**
 * Viewer della scheda reale, stile CAM/ODB++.
 *
 * Desktop: colonna destra sticky che accompagna hero e stack esploso;
 *          Three.js se il dispositivo lo regge, altrimenti stack CSS dei layer SVG.
 * Mobile:  immagine statica dei layer sovrapposti, con legenda in un menu.
 * Senza JS: resta la vista top statica (board-top.svg).
 *
 * @package EES
 */

$ees_pcb = ees_pcb();
if ( ! $ees_pcb ) {
	return;
}
$ees_layers = $ees_pcb['layers'];
$ees_files  = array(
	'bcu'        => 'layer-bcu.svg',
	'core'       => 'layer-core.svg',
	'drill'      => 'layer-drill.svg',
	'fcu'        => 'layer-fcu.svg',
	'mask'       => 'layer-mask.svg',
	'silk'       => 'layer-silk.svg',
	'components' => 'layer-comp.svg',
);
$ees_size = $ees_pcb['size'];
?>
<div class="pcb-viewer" data-pcb-viewer data-src="<?php echo esc_url( ees_pcb_url() ); ?>" data-enabled="<?php echo esc_attr( (int) ees_mod( 'hero_3d' ) ); ?>">
	<div class="pcb-viewer__sticky">
		<figure class="pcb-viewer__figure" aria-labelledby="pcb-caption">
			<div class="pcb-viewer__stage" data-pcb-stage-box style="--ar:<?php echo esc_attr( $ees_size[0] / $ees_size[1] ); ?>">
				<img class="pcb-viewer__poster" src="<?php echo esc_url( ees_pcb_url( 'board-top.svg' ) ); ?>" alt="" width="<?php echo esc_attr( round( $ees_size[0] * 10 ) ); ?>" height="<?php echo esc_attr( round( $ees_size[1] * 10 ) ); ?>" loading="lazy" decoding="async" data-pcb-poster>
				<div class="pcb-stack" data-pcb-stack hidden>
					<?php foreach ( array_reverse( array_keys( $ees_layers ) ) as $ees_i => $ees_id ) : ?>
						<div class="pcb-stack__layer" data-layer="<?php echo esc_attr( $ees_id ); ?>" style="--i:<?php echo esc_attr( $ees_i ); ?>">
							<img alt="" data-src="<?php echo esc_url( ees_pcb_url( $ees_files[ $ees_id ] ) ); ?>" width="762" height="381" decoding="async">
						</div>
					<?php endforeach; ?>
				</div>
			</div>
			<div class="pcb-viewer__canvas" data-pcb-canvas aria-hidden="true"></div>
			<div class="pcb-viewer__rulers" data-pcb-rulers aria-hidden="true"></div>
			<ol class="pcb-labels" data-pcb-labels aria-hidden="true">
				<?php foreach ( $ees_layers as $ees_id => $ees_layer ) : ?>
					<li class="pcb-labels__item" data-layer="<?php echo esc_attr( $ees_id ); ?>">
						<span class="pcb-labels__tag">
							<span class="pcb-labels__name"><?php echo esc_html( $ees_layer['name'] ); ?></span>
							<span class="pcb-labels__note"><?php echo esc_html( $ees_layer['note'] ); ?></span>
						</span>
					</li>
				<?php endforeach; ?>
			</ol>
			<figcaption class="pcb-viewer__caption" id="pcb-caption">
				<span class="screen-reader-text">
					<?php
					printf(
						/* translators: 1: larghezza mm, 2: altezza mm, 3: spessore mm */
						esc_html__( 'Scheda open hardware a 4 layer, %1$s × %2$s mm, spessore %3$s mm, mostrata come in un viewer CAM: rame, solder mask, serigrafia, forature e componenti con le altezze reali.', 'ees' ),
						esc_html( number_format_i18n( $ees_size[0], 1 ) ),
						esc_html( number_format_i18n( $ees_size[1], 1 ) ),
						esc_html( number_format_i18n( $ees_pcb['thickness'], 2 ) )
					);
					?>
				</span>
				<span class="pcb-hud" aria-hidden="true">
					<span class="pcb-hud__coords" data-pcb-coords>X <b>—</b> Y <b>—</b> mm</span>
					<span class="pcb-hud__pick" data-pcb-pick></span>
				</span>
			</figcaption>
		</figure>

		<div class="pcb-legend" data-pcb-legend>
			<button class="pcb-legend__toggle" type="button" aria-expanded="false" aria-controls="pcb-legend-list" data-pcb-legend-toggle>
				<?php esc_html_e( 'Layer', 'ees' ); ?>
				<span class="pcb-legend__count" data-pcb-legend-count><?php echo esc_html( count( $ees_layers ) . '/' . count( $ees_layers ) ); ?></span>
			</button>
			<ul class="pcb-legend__list" id="pcb-legend-list" role="list" aria-label="<?php esc_attr_e( 'Layer visibili della scheda', 'ees' ); ?>">
				<?php foreach ( $ees_layers as $ees_id => $ees_layer ) : ?>
					<li>
						<button class="pcb-legend__btn" type="button" aria-pressed="true" data-layer="<?php echo esc_attr( $ees_id ); ?>">
							<span class="pcb-swatch pcb-swatch--<?php echo esc_attr( $ees_id ); ?>" aria-hidden="true"></span>
							<?php echo esc_html( $ees_layer['name'] ); ?>
						</button>
					</li>
				<?php endforeach; ?>
			</ul>
		</div>
	</div>
</div>
