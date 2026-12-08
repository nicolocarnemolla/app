<?php
/**
 * Form di ricerca.
 *
 * @package EES
 */

$ees_sid = wp_unique_id( 'search-' );
?>
<form role="search" method="get" class="search-form" action="<?php echo esc_url( home_url( '/' ) ); ?>">
	<label class="screen-reader-text" for="<?php echo esc_attr( $ees_sid ); ?>"><?php esc_html_e( 'Cerca nel sito', 'ees' ); ?></label>
	<input type="search" id="<?php echo esc_attr( $ees_sid ); ?>" class="search-form__input" placeholder="<?php esc_attr_e( 'Cerca: X-Ray, EN 9100, prototipi…', 'ees' ); ?>" value="<?php echo get_search_query(); ?>" name="s">
	<button type="submit" class="btn btn--primary"><?php esc_html_e( 'Cerca', 'ees' ); ?></button>
</form>
