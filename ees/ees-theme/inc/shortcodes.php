<?php
/**
 * Componenti riutilizzabili: usati dai template e disponibili come shortcode
 * nell'editor (blocco "Shortcode").
 *
 * [ees_form] [ees_timeline] [ees_certifications group="system"] [ees_clients]
 * [ees_sectors] [ees_services] [ees_stats] [ees_cta title="" text=""]
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * Immagini di fallback dei settori (estratte da ees.it).
 */
function ees_sector_fallback_images() {
	return array(
		'settore-aerospazio-e-difesa'     => 'aerospazio',
		'settore-automotive'              => 'automotive',
		'settore-biomedicale'             => 'biomedicale',
		'settore-ferroviario'             => 'ferroviario',
		'settore-industriale'             => 'industriale',
		'settore-ricerca-e-innovazione'   => 'innovazione',
	);
}

/**
 * Card dei settori.
 */
function ees_render_sectors() {
	$pages = ees_child_pages( 'settori' );
	if ( ! $pages ) {
		return '';
	}
	$map = ees_sector_fallback_images();
	ob_start();
	echo '<ul class="sector-grid" role="list">';
	foreach ( $pages as $i => $page ) {
		$img = get_the_post_thumbnail( $page, 'ees-card', array( 'class' => 'sector-card__img', 'loading' => 'lazy', 'alt' => '' ) );
		if ( ! $img && isset( $map[ $page->post_name ] ) ) {
			$slug = $map[ $page->post_name ];
			$img  = sprintf(
				'<img class="sector-card__img" src="%1$s" srcset="%2$s 320w, %1$s 500w" sizes="(min-width: 900px) 30vw, 90vw" width="500" height="500" loading="lazy" decoding="async" alt="">',
				esc_url( ees_img( "sectors/{$slug}-500.webp" ) ),
				esc_url( ees_img( "sectors/{$slug}-320.webp" ) )
			);
		}
		printf(
			'<li class="sector-card" data-reveal style="--d:%5$s"><a class="sector-card__link" href="%1$s"><span class="sector-card__media">%2$s</span><span class="sector-card__body"><span class="sector-card__title">%3$s</span><span class="sector-card__text">%4$s</span><span class="sector-card__more">%6$s %7$s</span></span></a></li>',
			esc_url( get_permalink( $page ) ),
			$img, // phpcs:ignore -- markup immagine generato da WP o escapato sopra.
			esc_html( get_the_title( $page ) ),
			esc_html( wp_trim_words( get_the_excerpt( $page ), 16 ) ),
			esc_attr( ( $i % 3 ) * 0.08 ),
			esc_html__( 'Requisiti e approccio', 'ees' ),
			ees_icon( 'arrow' ) // phpcs:ignore
		);
	}
	echo '</ul>';
	return ob_get_clean();
}
add_shortcode( 'ees_sectors', 'ees_render_sectors' );

/**
 * Le 3 fasi dei servizi, collegate da una traccia che si disegna allo scroll.
 */
function ees_render_services() {
	$pages = ees_child_pages( 'servizi' );
	if ( ! $pages ) {
		return '';
	}
	ob_start();
	?>
	<div class="service-flow" data-circuit>
		<svg class="service-flow__trace" viewBox="0 0 1000 40" preserveAspectRatio="none" aria-hidden="true" focusable="false">
			<path class="draw" d="M0 20 H320 L340 8 H660 L680 32 H1000" />
		</svg>
		<ol class="service-flow__list" role="list">
			<?php foreach ( $pages as $i => $page ) : ?>
				<li class="service-card" data-reveal style="--d:<?php echo esc_attr( $i * 0.12 ); ?>">
					<span class="service-card__node" aria-hidden="true"><span><?php echo esc_html( sprintf( '%02d', $i + 1 ) ); ?></span></span>
					<h3 class="service-card__title"><a href="<?php echo esc_url( get_permalink( $page ) ); ?>"><?php echo esc_html( get_the_title( $page ) ); ?></a></h3>
					<p class="service-card__text"><?php echo esc_html( get_the_excerpt( $page ) ); ?></p>
					<span class="service-card__more" aria-hidden="true"><?php esc_html_e( 'Approfondisci', 'ees' ); ?> <?php echo ees_icon( 'arrow' ); // phpcs:ignore ?></span>
				</li>
			<?php endforeach; ?>
		</ol>
	</div>
	<?php
	return ob_get_clean();
}
add_shortcode( 'ees_services', 'ees_render_services' );

/**
 * Converte "280.000+" in [280000, '', '+'] per il contatore.
 *
 * @param string $value Valore.
 * @return array{0:int,1:string,2:string}
 */
function ees_parse_stat( $value ) {
	if ( preg_match( '/^([^0-9]*)([0-9.\s]+)(.*)$/u', $value, $m ) ) {
		return array( (int) str_replace( array( '.', ' ' ), '', $m[2] ), $m[1], $m[3] );
	}
	return array( 0, '', $value );
}

/**
 * Numeri con contatore.
 */
function ees_render_stats() {
	ob_start();
	echo '<ul class="stats" role="list">';
	for ( $i = 1; $i <= 4; $i++ ) {
		$value = (string) ees_mod( "stat{$i}_value" );
		if ( '' === $value ) {
			continue;
		}
		list( $num, $pre, $suf ) = ees_parse_stat( $value );
		printf(
			'<li class="stat" data-reveal style="--d:%5$s"><span class="stat__value" data-count="%1$d" data-prefix="%2$s" data-suffix="%3$s">%4$s</span><span class="stat__label">%6$s</span></li>',
			(int) $num,
			esc_attr( $pre ),
			esc_attr( $suf ),
			esc_html( $value ),
			esc_attr( ( $i - 1 ) * 0.08 ),
			esc_html( ees_mod( "stat{$i}_label" ) )
		);
	}
	echo '</ul>';
	return ob_get_clean();
}
add_shortcode( 'ees_stats', 'ees_render_stats' );

/**
 * Testo alternativo delle foto di default (descrive la scena reale).
 *
 * @param int $i Numero della foto.
 */
function ees_people_default_alt( $i ) {
	$alts = array(
		1 => __( 'Operatore EES in camice antistatico davanti alla linea SMT', 'ees' ),
		2 => __( 'Due tecnici EES alla postazione di ispezione con microscopio e monitor', 'ees' ),
		3 => __( 'Operatore EES al terminale della SMT Linea 1', 'ees' ),
	);
	return $alts[ $i ] ?? '';
}

/**
 * Foto reali delle persone EES (Customizer → Persone).
 *
 * Senza foto caricate la galleria non compare ai visitatori; chi può modificare
 * il tema vede i riquadri segnaposto con lo scatto suggerito.
 *
 * @return string HTML, vuoto se non c'è nulla da mostrare.
 */
function ees_render_people() {
	$editor = current_user_can( 'edit_theme_options' ) || is_customize_preview();
	$items  = array();
	for ( $i = 1; $i <= 3; $i++ ) {
		$id      = (int) ees_mod( "people{$i}_image" );
		$caption = (string) ees_mod( "people{$i}_caption" );
		$img     = '';
		if ( $id ) {
			$alt = trim( (string) get_post_meta( $id, '_wp_attachment_image_alt', true ) );
			$img = wp_get_attachment_image(
				$id,
				1 === $i ? 'large' : 'medium_large',
				false,
				array(
					'class'   => 'people__img',
					'alt'     => '' !== $alt ? $alt : $caption,
					'loading' => 'lazy',
					'sizes'   => 1 === $i ? '(min-width: 1024px) 60vw, 100vw' : '(min-width: 1024px) 30vw, 100vw',
				)
			);
		}
		// Senza foto caricata: foto reale di default dal sito ees.it (assets/img/people).
		$default = "people/people-{$i}.webp";
		if ( ! $img && is_readable( EES_DIR . '/assets/img/' . $default ) ) {
			$size = 1 === $i ? array( 582, 776 ) : array( 548, 364 );
			$img  = sprintf(
				'<img class="people__img" src="%1$s" width="%2$d" height="%3$d" alt="%4$s" loading="lazy" decoding="async">',
				esc_url( ees_img( $default ) ),
				$size[0],
				$size[1],
				esc_attr( ees_people_default_alt( $i ) )
			);
		}
		if ( $img || $editor ) {
			$items[] = array( $img, $caption );
		}
	}
	$real = array_filter( $items, static fn( $it ) => '' !== $it[0] );
	if ( ! $real && ! $editor ) {
		return '';
	}
	ob_start();
	echo '<div class="people" data-reveal>';
	foreach ( $items as $n => list( $img, $caption ) ) {
		echo '<figure class="people__item people__item--' . (int) ( $n + 1 ) . '">';
		if ( $img ) {
			echo $img; // phpcs:ignore WordPress.Security.EscapeOutput -- wp_get_attachment_image.
		} else {
			echo '<div class="people__placeholder"><span>' . esc_html__( '[DA COMPLETARE: foto reale]', 'ees' ) . '</span><small>' . esc_html__( 'Visibile solo a chi modifica il sito. Carica la foto in Personalizza → EES → Persone.', 'ees' ) . '</small></div>';
		}
		if ( $caption ) {
			echo '<figcaption class="people__caption">' . esc_html( $caption ) . '</figcaption>';
		}
		echo '</figure>';
	}
	echo '</div>';
	return ob_get_clean();
}
add_shortcode( 'ees_people', 'ees_render_people' );

/**
 * Timeline del flusso (tracciabilità).
 */
function ees_render_timeline() {
	ob_start();
	?>
	<div class="timeline" data-timeline>
		<div class="timeline__track" aria-hidden="true"><span class="timeline__progress"></span><span class="timeline__pulse"></span></div>
		<ol class="timeline__list" role="list">
			<?php
			for ( $i = 1; $i <= 4; $i++ ) :
				$title = ees_mod( "step{$i}_title" );
				if ( ! $title ) {
					continue;
				}
				?>
				<li class="timeline__step" data-step>
					<span class="timeline__node" aria-hidden="true"></span>
					<span class="timeline__num"><?php echo esc_html( sprintf( '%02d', $i ) ); ?></span>
					<h3 class="timeline__title"><?php echo esc_html( $title ); ?></h3>
					<p class="timeline__text"><?php echo esc_html( ees_mod( "step{$i}_text" ) ); ?></p>
				</li>
			<?php endfor; ?>
		</ol>
	</div>
	<?php
	return ob_get_clean();
}
add_shortcode( 'ees_timeline', 'ees_render_timeline' );

/**
 * Certificazioni (CPT ees_cert).
 *
 * @param array $atts { group: filtra per gruppo; compact: 1 = solo badge }.
 */
function ees_render_certifications( $atts = array() ) {
	$atts  = shortcode_atts( array( 'group' => '', 'compact' => '0' ), $atts, 'ees_certifications' );
	$query = array(
		'post_type'      => 'ees_cert',
		'posts_per_page' => 30,
		'orderby'        => 'menu_order',
		'order'          => 'ASC',
		'no_found_rows'  => true,
	);
	if ( $atts['group'] ) {
		$query['meta_query'] = array( array( 'key' => '_ees_group', 'value' => sanitize_key( $atts['group'] ) ) ); // phpcs:ignore WordPress.DB.SlowDBQuery
	}
	$certs = get_posts( $query );
	if ( ! $certs ) {
		return '';
	}
	$compact = '1' === $atts['compact'];
	ob_start();
	echo '<ul class="certs' . ( $compact ? ' certs--compact' : '' ) . '" role="list">';
	foreach ( $certs as $i => $cert ) {
		$pdf = get_post_meta( $cert->ID, '_ees_pdf', true );
		echo '<li class="cert" data-reveal style="--d:' . esc_attr( ( $i % 4 ) * 0.06 ) . '">';
		echo '<span class="cert__chip" aria-hidden="true">' . ees_icon( 'chip' ) . '</span>'; // phpcs:ignore
		echo '<span class="cert__name">' . esc_html( get_the_title( $cert ) ) . '</span>';
		if ( ! $compact && has_excerpt( $cert ) ) {
			echo '<span class="cert__text">' . esc_html( get_the_excerpt( $cert ) ) . '</span>';
		}
		if ( $pdf ) {
			printf(
				'<a class="cert__download" href="%1$s" download>%2$s<span>%3$s</span><span class="screen-reader-text"> %4$s</span></a>',
				esc_url( $pdf ),
				ees_icon( 'download' ), // phpcs:ignore
				esc_html__( 'PDF', 'ees' ),
				/* translators: %s: certificazione */
				esc_html( sprintf( __( 'Scarica il certificato %s', 'ees' ), get_the_title( $cert ) ) )
			);
		}
		echo '</li>';
	}
	echo '</ul>';
	return ob_get_clean();
}
add_shortcode( 'ees_certifications', 'ees_render_certifications' );

/**
 * Loghi clienti (CPT ees_client, fallback sulle immagini estratte).
 */
function ees_render_clients() {
	$clients = get_posts(
		array(
			'post_type'      => 'ees_client',
			'posts_per_page' => 40,
			'orderby'        => 'menu_order',
			'order'          => 'ASC',
			'no_found_rows'  => true,
		)
	);
	ob_start();
	echo '<ul class="clients" role="list">';
	if ( $clients ) {
		foreach ( $clients as $client ) {
			$img = get_the_post_thumbnail( $client, 'medium', array( 'class' => 'clients__img', 'loading' => 'lazy', 'alt' => get_the_title( $client ) ) );
			if ( $img ) {
				echo '<li class="clients__item">' . $img . '</li>'; // phpcs:ignore
			}
		}
	} else {
		foreach ( glob( EES_DIR . '/assets/img/clients/*.webp' ) as $file ) {
			$name = ucwords( str_replace( '-', ' ', basename( $file, '.webp' ) ) );
			printf( '<li class="clients__item"><img class="clients__img" src="%s" width="471" height="198" loading="lazy" decoding="async" alt="%s"></li>', esc_url( ees_img( 'clients/' . basename( $file ) ) ), esc_attr( $name ) );
		}
	}
	echo '</ul>';
	return ob_get_clean();
}
add_shortcode( 'ees_clients', 'ees_render_clients' );

/**
 * Form preventivo.
 */
add_shortcode(
	'ees_form',
	function () {
		ob_start();
		ees_render_quote_form();
		return ob_get_clean();
	}
);

/**
 * Fascia CTA finale.
 *
 * @param array $atts title, text.
 */
function ees_render_cta( $atts = array() ) {
	$atts = shortcode_atts(
		array(
			'title' => ees_mod( 'contact_title' ),
			'text'  => ees_mod( 'contact_text' ),
		),
		$atts,
		'ees_cta'
	);
	ob_start();
	?>
	<section class="cta-band" aria-labelledby="cta-band-title">
		<div class="container cta-band__inner" data-reveal>
			<svg class="cta-band__trace" viewBox="0 0 400 120" aria-hidden="true" focusable="false" data-circuit><path class="draw" d="M0 100 H120 L160 60 H300 L330 30 H400"/><circle cx="300" cy="60" r="5"/></svg>
			<div>
				<p class="eyebrow"><?php echo esc_html( ees_mod( 'contact_eyebrow' ) ); ?></p>
				<h2 class="cta-band__title" id="cta-band-title"><?php echo esc_html( $atts['title'] ); ?></h2>
				<p class="cta-band__text"><?php echo esc_html( $atts['text'] ); ?></p>
			</div>
			<div class="cta-band__actions">
				<?php echo ees_button( ees_mod( 'cta_label' ), ees_quote_url(), 'primary', array( 'class' => 'btn--lg' ) ); // phpcs:ignore ?>
				<a class="cta-band__phone" href="tel:<?php echo esc_attr( preg_replace( '/[^0-9+]/', '', ees_mod( 'phone' ) ) ); ?>"><?php echo ees_icon( 'phone' ); // phpcs:ignore ?><span><?php echo esc_html( ees_mod( 'phone' ) ); ?></span></a>
			</div>
		</div>
	</section>
	<?php
	return ob_get_clean();
}
add_shortcode( 'ees_cta', 'ees_render_cta' );

/**
 * Recapiti e sedi (pagina Contatti).
 */
add_shortcode(
	'ees_contact_details',
	function () {
		ob_start();
		get_template_part( 'template-parts/contact-details' );
		printf(
			'<div class="contact-sites"><p><strong>%1$s</strong><br>%2$s</p><p><strong>%3$s</strong><br>%4$s</p><p class="ees-small">%5$s</p><a class="link-arrow" href="%6$s" rel="noopener" target="_blank">%7$s%8$s</a></div>',
			esc_html__( 'Sede operativa', 'ees' ),
			nl2br( esc_html( ees_mod( 'address_legal' ) ) ),
			esc_html__( 'Sede produttiva', 'ees' ),
			nl2br( esc_html( ees_mod( 'address_prod' ) ) ),
			esc_html__( 'Uscita autostradale Genova Aeroporto (A10)', 'ees' ),
			esc_url( ees_mod( 'maps_url' ) ),
			esc_html__( 'Trova le indicazioni', 'ees' ),
			ees_icon( 'arrow' ) // phpcs:ignore
		);
		return ob_get_clean();
	}
);
