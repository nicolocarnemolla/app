<?php
/**
 * Walker del menu principale come "mappa di circuito".
 *
 * Ogni voce di primo livello è un nodo (pad + etichetta). Le voci con figli
 * hanno un vero <button aria-expanded> che apre il ventaglio delle sottovoci.
 * Le tracce SVG che collegano i nodi sono disegnate in JS sopra questo markup
 * (puramente decorative, aria-hidden), quindi il menu resta una lista di link.
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

/**
 * Walker per wp_nav_menu( theme_location = primary ).
 */
class EES_Circuit_Walker extends Walker_Nav_Menu {

	/**
	 * Indice progressivo delle voci di primo livello.
	 *
	 * @var int
	 */
	private $top_index = 0;

	/**
	 * Id della voce genitore corrente (per aria-controls).
	 *
	 * @var int
	 */
	private $current_parent = 0;

	/**
	 * Apertura del sottolivello (ventaglio).
	 *
	 * @param string   $output Output.
	 * @param int      $depth  Profondità.
	 * @param stdClass $args   Argomenti.
	 */
	public function start_lvl( &$output, $depth = 0, $args = null ) {
		$id      = 'circuit-fan-' . $this->current_parent;
		$output .= sprintf( '<ul class="circuit__fan" id="%s" role="list">', esc_attr( $id ) );
	}

	/**
	 * Chiusura del sottolivello.
	 *
	 * @param string   $output Output.
	 * @param int      $depth  Profondità.
	 * @param stdClass $args   Argomenti.
	 */
	public function end_lvl( &$output, $depth = 0, $args = null ) {
		$output .= '</ul>';
	}

	/**
	 * Singola voce.
	 *
	 * @param string   $output            Output.
	 * @param WP_Post  $data_object       Voce di menu.
	 * @param int      $depth             Profondità.
	 * @param stdClass $args              Argomenti.
	 * @param int      $current_object_id Id corrente.
	 */
	public function start_el( &$output, $data_object, $depth = 0, $args = null, $current_object_id = 0 ) {
		$item         = $data_object;
		$has_children = ! empty( $args->walker->has_children );
		$is_current   = $item->current || $item->current_item_ancestor || $item->current_item_parent;
		$preview      = $this->preview_for( $item );

		$classes = array( 0 === $depth ? 'circuit__item' : 'circuit__sub' );
		if ( $has_children ) {
			$classes[] = 'has-children';
		}
		if ( $is_current ) {
			$classes[] = 'is-current';
		}

		$attrs = sprintf(
			' class="%s" data-preview-title="%s" data-preview-text="%s"%s',
			esc_attr( implode( ' ', $classes ) ),
			esc_attr( wp_strip_all_tags( $item->title ) ),
			esc_attr( $preview['text'] ),
			$preview['img'] ? ' data-preview-img="' . esc_url( $preview['img'] ) . '"' : ''
		);

		$link_attrs = ' href="' . esc_url( $item->url ) . '"';
		if ( $item->current ) {
			$link_attrs .= ' aria-current="page"';
		}
		if ( ! empty( $item->target ) ) {
			$link_attrs .= ' target="' . esc_attr( $item->target ) . '" rel="noopener"';
		}

		$title = apply_filters( 'nav_menu_item_title', $item->title, $item, $args, $depth );

		if ( 0 === $depth ) {
			++$this->top_index;
			$this->current_parent = (int) $item->ID;

			$output .= '<li' . $attrs . ' style="--i:' . (int) $this->top_index . '">';
			$output .= '<div class="circuit__row">';
			$output .= '<span class="circuit__pad" aria-hidden="true"></span>';
			$output .= '<a class="circuit__link"' . $link_attrs . '>';
			$output .= '<span class="circuit__index" aria-hidden="true">' . esc_html( sprintf( '%02d', $this->top_index ) ) . '</span>';
			$output .= '<span class="circuit__label">' . wp_kses_post( $title ) . '</span></a>';
			if ( $has_children ) {
				$output .= sprintf(
					'<button type="button" class="circuit__toggle" aria-expanded="false" aria-controls="circuit-fan-%1$d"><span class="screen-reader-text">%2$s</span>%3$s</button>',
					(int) $item->ID,
					/* translators: %s: voce di menu */
					esc_html( sprintf( __( 'Mostra le sottovoci di %s', 'ees' ), wp_strip_all_tags( $item->title ) ) ),
					ees_icon( 'plus' )
				);
			}
			$output .= '</div>';
		} else {
			$output .= '<li' . $attrs . '>';
			$output .= '<a class="circuit__sublink"' . $link_attrs . '><span class="circuit__subpad" aria-hidden="true"></span>' . wp_kses_post( $title ) . '</a>';
		}
	}

	/**
	 * Chiusura voce.
	 *
	 * @param string   $output      Output.
	 * @param WP_Post  $data_object Voce.
	 * @param int      $depth       Profondità.
	 * @param stdClass $args        Argomenti.
	 */
	public function end_el( &$output, $data_object, $depth = 0, $args = null ) {
		$output .= '</li>';
	}

	/**
	 * Anteprima della voce: descrizione della voce di menu, oppure riassunto
	 * della pagina collegata; immagine in evidenza della pagina se presente.
	 *
	 * @param WP_Post $item Voce.
	 * @return array{text:string,img:string}
	 */
	private function preview_for( $item ) {
		$text = trim( (string) $item->description );
		$img  = '';
		if ( 'post_type' === $item->type && $item->object_id ) {
			$post = get_post( (int) $item->object_id );
			if ( $post ) {
				if ( '' === $text && has_excerpt( $post ) ) {
					$text = get_the_excerpt( $post );
				}
				$img = (string) get_the_post_thumbnail_url( $post, 'ees-preview' );
			}
		}
		return array(
			'text' => wp_trim_words( wp_strip_all_tags( $text ), 26 ),
			'img'  => $img,
		);
	}
}

/**
 * Fallback se il menu non è ancora assegnato: pagine di primo livello.
 */
function ees_menu_fallback() {
	echo '<ul class="circuit" role="list">';
	$i = 0;
	foreach ( get_pages( array( 'parent' => 0, 'sort_column' => 'menu_order' ) ) as $page ) {
		++$i;
		printf(
			'<li class="circuit__item" style="--i:%1$d"><div class="circuit__row"><span class="circuit__pad" aria-hidden="true"></span><a class="circuit__link" href="%2$s"><span class="circuit__index" aria-hidden="true">%3$02d</span><span class="circuit__label">%4$s</span></a></div></li>',
			(int) $i,
			esc_url( get_permalink( $page ) ),
			(int) $i,
			esc_html( get_the_title( $page ) )
		);
	}
	echo '</ul>';
}
