<?php
/**
 * Recapiti diretti (accanto al form).
 *
 * @package EES
 */

?>
<ul class="contact-details" role="list">
	<li><?php echo ees_icon( 'phone' ); // phpcs:ignore ?><a href="tel:<?php echo esc_attr( preg_replace( '/[^0-9+]/', '', ees_mod( 'phone' ) ) ); ?>"><?php echo esc_html( ees_mod( 'phone' ) ); ?></a></li>
	<li><?php echo ees_icon( 'mail' ); // phpcs:ignore ?><a href="mailto:<?php echo esc_attr( antispambot( ees_mod( 'email' ) ) ); ?>"><?php echo esc_html( antispambot( ees_mod( 'email' ) ) ); ?></a></li>
	<li><?php echo ees_icon( 'pin' ); // phpcs:ignore ?><span><?php echo esc_html( str_replace( "\n", ' — ', ees_mod( 'address_prod' ) ) ); ?></span></li>
</ul>
