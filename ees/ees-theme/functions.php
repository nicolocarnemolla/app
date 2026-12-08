<?php
/**
 * EES Hi-Rel — bootstrap del tema.
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

define( 'EES_VERSION', '1.0.0' );
define( 'EES_DIR', get_template_directory() );
define( 'EES_URI', get_template_directory_uri() );

$ees_includes = array(
	'inc/helpers.php',
	'inc/setup.php',
	'inc/assets.php',
	'inc/pcb.php',
	'inc/customizer.php',
	'inc/post-types.php',
	'inc/class-ees-circuit-walker.php',
	'inc/shortcodes.php',
	'inc/form.php',
	'inc/seo.php',
	'inc/importer.php',
);

foreach ( $ees_includes as $ees_file ) {
	require_once EES_DIR . '/' . $ees_file;
}
