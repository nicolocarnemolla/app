<?php
/**
 * Contenuti strutturati editabili da admin:
 * - Clienti (logo = immagine in evidenza, ordine = attributo "Ordine")
 * - Certificazioni (titolo, riassunto, PDF, gruppo)
 * - Richieste (ricevute dal form, private)
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

add_action(
	'init',
	function () {
		register_post_type(
			'ees_client',
			array(
				'labels'        => array(
					'name'          => __( 'Clienti', 'ees' ),
					'singular_name' => __( 'Cliente', 'ees' ),
					'add_new_item'  => __( 'Aggiungi cliente', 'ees' ),
					'edit_item'     => __( 'Modifica cliente', 'ees' ),
					'featured_image' => __( 'Logo cliente', 'ees' ),
					'set_featured_image' => __( 'Imposta logo', 'ees' ),
				),
				'public'        => false,
				'show_ui'       => true,
				'show_in_rest'  => true,
				'menu_icon'     => 'dashicons-groups',
				'menu_position' => 21,
				'supports'      => array( 'title', 'thumbnail', 'page-attributes' ),
			)
		);

		register_post_type(
			'ees_cert',
			array(
				'labels'        => array(
					'name'          => __( 'Certificazioni', 'ees' ),
					'singular_name' => __( 'Certificazione', 'ees' ),
					'add_new_item'  => __( 'Aggiungi certificazione', 'ees' ),
					'edit_item'     => __( 'Modifica certificazione', 'ees' ),
				),
				'public'        => false,
				'show_ui'       => true,
				'show_in_rest'  => true,
				'menu_icon'     => 'dashicons-awards',
				'menu_position' => 22,
				'supports'      => array( 'title', 'excerpt', 'page-attributes' ),
			)
		);

		register_post_type(
			'ees_request',
			array(
				'labels'          => array(
					'name'          => __( 'Richieste', 'ees' ),
					'singular_name' => __( 'Richiesta', 'ees' ),
				),
				'public'          => false,
				'show_ui'         => true,
				'menu_icon'       => 'dashicons-email-alt',
				'menu_position'   => 23,
				'supports'        => array( 'title', 'editor' ),
				'capability_type' => 'post',
				'capabilities'    => array( 'create_posts' => 'do_not_allow' ),
				'map_meta_cap'    => true,
			)
		);

		foreach ( array( '_ees_pdf', '_ees_group' ) as $key ) {
			register_post_meta(
				'ees_cert',
				$key,
				array(
					'type'          => 'string',
					'single'        => true,
					'show_in_rest'  => true,
					'auth_callback' => function () {
						return current_user_can( 'edit_posts' );
					},
				)
			);
		}
	}
);

/**
 * Gruppi di certificazioni.
 */
function ees_cert_groups() {
	return array(
		'system'     => __( 'Sistema di gestione', 'ees' ),
		'people'     => __( 'Persone e processo', 'ees' ),
		'membership' => __( 'Membership e valutazioni', 'ees' ),
		'origin'     => __( 'Made in Italy', 'ees' ),
	);
}

add_action(
	'add_meta_boxes_ees_cert',
	function () {
		add_meta_box(
			'ees-cert',
			__( 'Documento', 'ees' ),
			function ( $post ) {
				wp_nonce_field( 'ees_cert_meta', 'ees_cert_nonce' );
				$pdf   = get_post_meta( $post->ID, '_ees_pdf', true );
				$group = get_post_meta( $post->ID, '_ees_group', true );
				echo '<p><label for="ees_pdf"><strong>' . esc_html__( 'URL del PDF (vuoto = non scaricabile)', 'ees' ) . '</strong></label><br>';
				echo '<input type="url" class="widefat" id="ees_pdf" name="_ees_pdf" value="' . esc_attr( $pdf ) . '"></p>';
				echo '<p><label for="ees_group"><strong>' . esc_html__( 'Gruppo', 'ees' ) . '</strong></label><br><select id="ees_group" name="_ees_group">';
				foreach ( ees_cert_groups() as $k => $label ) {
					printf( '<option value="%s"%s>%s</option>', esc_attr( $k ), selected( $group, $k, false ), esc_html( $label ) );
				}
				echo '</select></p><p class="description">' . esc_html__( 'Il Riassunto è la descrizione breve mostrata sotto il nome.', 'ees' ) . '</p>';
			},
			'ees_cert',
			'normal'
		);
	}
);

add_action(
	'save_post_ees_cert',
	function ( $post_id ) {
		if ( ! isset( $_POST['ees_cert_nonce'] ) || ! wp_verify_nonce( sanitize_key( $_POST['ees_cert_nonce'] ), 'ees_cert_meta' ) || ! current_user_can( 'edit_post', $post_id ) ) {
			return;
		}
		update_post_meta( $post_id, '_ees_pdf', esc_url_raw( wp_unslash( $_POST['_ees_pdf'] ?? '' ) ) );
		$group = sanitize_key( $_POST['_ees_group'] ?? 'system' );
		update_post_meta( $post_id, '_ees_group', array_key_exists( $group, ees_cert_groups() ) ? $group : 'system' );
	}
);

/* Colonna logo nell'elenco clienti. */
add_filter(
	'manage_ees_client_posts_columns',
	function ( $cols ) {
		return array_slice( $cols, 0, 1, true ) + array( 'ees_logo' => __( 'Logo', 'ees' ) ) + array_slice( $cols, 1, null, true );
	}
);
add_action(
	'manage_ees_client_posts_custom_column',
	function ( $col, $post_id ) {
		if ( 'ees_logo' === $col ) {
			echo get_the_post_thumbnail( $post_id, array( 120, 50 ) );
		}
	},
	10,
	2
);
