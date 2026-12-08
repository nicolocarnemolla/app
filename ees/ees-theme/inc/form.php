<?php
/**
 * Form "Richiedi un preventivo": rendering e gestione invio.
 *
 * Sicurezza: nonce, honeypot, time-trap firmato, rate limit per IP,
 * controllo MIME reale e dimensione dell'allegato, salvataggio come
 * richiesta privata (nessuna richiesta persa se l'email fallisce).
 * Funziona anche senza JavaScript (POST classico + redirect).
 *
 * @package EES
 */

defined( 'ABSPATH' ) || exit;

const EES_FORM_MAX_BYTES = 10 * MB_IN_BYTES;

/**
 * Tipi di file ammessi per l'allegato.
 */
function ees_form_mimes() {
	return array(
		'pdf'      => 'application/pdf',
		'zip'      => 'application/zip',
		'jpg|jpeg' => 'image/jpeg',
		'png'      => 'image/png',
	);
}

/**
 * Tipi di richiesta configurati nel Customizer.
 *
 * @return string[]
 */
function ees_form_types() {
	return array_values( array_filter( array_map( 'trim', explode( "\n", (string) ees_mod( 'form_types' ) ) ) ) );
}

/**
 * Token anti-bot con timestamp firmato.
 */
function ees_form_token() {
	$t = time();
	return $t . '.' . substr( hash_hmac( 'sha256', (string) $t, wp_salt( 'nonce' ) ), 0, 16 );
}

/**
 * URL dell'informativa privacy.
 */
function ees_privacy_url() {
	$url = (string) ees_mod( 'privacy_url' );
	return $url ? $url : get_privacy_policy_url();
}

/**
 * Stampa il form.
 *
 * @param array $args { id: ancora, title: bool }.
 */
function ees_render_quote_form( $args = array() ) {
	static $instance = 0;
	++$instance;
	$p      = 'q' . $instance . '-';
	$types  = ees_form_types();
	$sent   = isset( $_GET['ees_sent'] ); // phpcs:ignore WordPress.Security.NonceVerification
	$failed = isset( $_GET['ees_error'] ); // phpcs:ignore WordPress.Security.NonceVerification
	$privacy = ees_privacy_url();
	?>
	<form class="quote-form" action="<?php echo esc_url( admin_url( 'admin-post.php' ) ); ?>" method="post" enctype="multipart/form-data" novalidate data-quote-form>
		<input type="hidden" name="action" value="ees_quote">
		<input type="hidden" name="ees_ts" value="<?php echo esc_attr( ees_form_token() ); ?>">
		<input type="hidden" name="ees_return" value="<?php echo esc_url( get_permalink() ? get_permalink() : home_url( '/' ) ); ?>">
		<?php wp_nonce_field( 'ees_quote', 'ees_nonce' ); ?>

		<div class="quote-form__hp" aria-hidden="true">
			<label for="<?php echo esc_attr( $p ); ?>website"><?php esc_html_e( 'Non compilare questo campo', 'ees' ); ?></label>
			<input type="text" id="<?php echo esc_attr( $p ); ?>website" name="ees_website" tabindex="-1" autocomplete="off">
		</div>

		<div class="quote-form__summary" role="alert" tabindex="-1" data-form-summary <?php echo $failed ? '' : 'hidden'; ?>>
			<?php echo ees_icon( 'alert' ); // phpcs:ignore ?>
			<p data-form-summary-text><?php echo $failed ? esc_html__( 'Invio non riuscito. Controlla i campi e riprova, oppure scrivi a ees@ees.it.', 'ees' ) : ''; ?></p>
		</div>

		<div class="quote-form__grid">
			<?php
			ees_form_field( $p, 'name', __( 'Nome e cognome', 'ees' ), 'text', array( 'autocomplete' => 'name' ) );
			ees_form_field( $p, 'company', __( 'Azienda', 'ees' ), 'text', array( 'autocomplete' => 'organization' ) );
			ees_form_field( $p, 'email', __( 'Email di lavoro', 'ees' ), 'email', array( 'autocomplete' => 'email', 'inputmode' => 'email' ) );
			?>
			<div class="field" data-field>
				<label class="field__label" for="<?php echo esc_attr( $p ); ?>type"><?php esc_html_e( 'Tipo di richiesta', 'ees' ); ?> <span class="field__req" aria-hidden="true">*</span></label>
				<div class="field__control field__control--select">
					<select id="<?php echo esc_attr( $p ); ?>type" name="ees_type" required aria-describedby="<?php echo esc_attr( $p ); ?>type-error">
						<option value=""><?php esc_html_e( 'Scegli…', 'ees' ); ?></option>
						<?php foreach ( $types as $type ) : ?>
							<option value="<?php echo esc_attr( $type ); ?>"><?php echo esc_html( $type ); ?></option>
						<?php endforeach; ?>
					</select>
				</div>
				<p class="field__error" id="<?php echo esc_attr( $p ); ?>type-error" data-error></p>
			</div>
			<div class="field field--full" data-field>
				<label class="field__label" for="<?php echo esc_attr( $p ); ?>message"><?php esc_html_e( 'Messaggio', 'ees' ); ?> <span class="field__req" aria-hidden="true">*</span></label>
				<p class="field__hint" id="<?php echo esc_attr( $p ); ?>message-hint"><?php esc_html_e( 'Quantità, tempi, settore, stadio del progetto: bastano poche righe.', 'ees' ); ?></p>
				<div class="field__control">
					<textarea id="<?php echo esc_attr( $p ); ?>message" name="ees_message" rows="5" required maxlength="5000" aria-describedby="<?php echo esc_attr( $p ); ?>message-hint <?php echo esc_attr( $p ); ?>message-error"></textarea>
				</div>
				<p class="field__error" id="<?php echo esc_attr( $p ); ?>message-error" data-error></p>
			</div>
			<div class="field field--full field--file" data-field>
				<span class="field__label" id="<?php echo esc_attr( $p ); ?>file-label"><?php esc_html_e( 'Allegato', 'ees' ); ?> <span class="field__opt"><?php esc_html_e( '(facoltativo)', 'ees' ); ?></span></span>
				<label class="file-drop" for="<?php echo esc_attr( $p ); ?>file">
					<?php echo ees_icon( 'file' ); // phpcs:ignore ?>
					<span class="file-drop__text" data-file-name><?php esc_html_e( 'Trascina qui BOM, Gerber o specifiche, oppure scegli un file', 'ees' ); ?></span>
					<span class="file-drop__hint" id="<?php echo esc_attr( $p ); ?>file-hint">
						<?php
						printf(
							/* translators: %s: link per file pesanti */
							wp_kses( __( 'PDF, ZIP, JPG o PNG fino a 10 MB. File più pesanti: <a href="%s">ees.cloud</a>', 'ees' ), array( 'a' => array( 'href' => array() ) ) ),
							esc_url( ees_mod( 'heavy_files_url' ) )
						);
						?>
					</span>
				</label>
				<input class="file-drop__input" type="file" id="<?php echo esc_attr( $p ); ?>file" name="ees_file" accept=".pdf,.zip,.jpg,.jpeg,.png" aria-labelledby="<?php echo esc_attr( $p ); ?>file-label" aria-describedby="<?php echo esc_attr( $p ); ?>file-hint <?php echo esc_attr( $p ); ?>file-error">
				<p class="field__error" id="<?php echo esc_attr( $p ); ?>file-error" data-error></p>
			</div>
			<div class="field field--full field--check" data-field>
				<input type="checkbox" id="<?php echo esc_attr( $p ); ?>consent" name="ees_consent" value="1" required aria-describedby="<?php echo esc_attr( $p ); ?>consent-error">
				<label for="<?php echo esc_attr( $p ); ?>consent">
					<?php
					if ( $privacy ) {
						printf(
							/* translators: %s: URL informativa */
							wp_kses( __( 'Ho letto l’<a href="%s">informativa privacy</a> e acconsento al trattamento dei dati per rispondere alla richiesta (GDPR art. 13).', 'ees' ), array( 'a' => array( 'href' => array() ) ) ),
							esc_url( $privacy )
						);
					} else {
						esc_html_e( 'Ho letto l’informativa privacy e acconsento al trattamento dei dati per rispondere alla richiesta (GDPR art. 13).', 'ees' );
					}
					?>
					<span class="field__req" aria-hidden="true">*</span>
				</label>
				<p class="field__error" id="<?php echo esc_attr( $p ); ?>consent-error" data-error></p>
			</div>
		</div>

		<div class="quote-form__actions">
			<button type="submit" class="btn btn--primary btn--lg" data-submit>
				<span data-submit-label><?php echo esc_html( ees_mod( 'cta_label' ) ); ?></span>
				<?php echo ees_icon( 'arrow' ); // phpcs:ignore ?>
				<span class="btn__spinner" aria-hidden="true"></span>
			</button>
			<p class="quote-form__note"><?php esc_html_e( 'Rispondiamo con un referente tecnico. * campi obbligatori', 'ees' ); ?></p>
		</div>
		<p class="screen-reader-text" role="status" aria-live="polite" data-form-status></p>
	</form>

	<div class="quote-success" tabindex="-1" data-form-success <?php echo $sent ? '' : 'hidden'; ?>>
		<span class="quote-success__icon"><?php echo ees_icon( 'check' ); // phpcs:ignore ?></span>
		<h3 class="quote-success__title"><?php esc_html_e( 'Richiesta inviata. Grazie.', 'ees' ); ?></h3>
		<p><?php esc_html_e( 'L’abbiamo ricevuta e la stiamo girando al referente tecnico giusto. Ti ricontattiamo all’email che hai indicato.', 'ees' ); ?></p>
		<p class="quote-success__alt">
			<?php
			printf(
				/* translators: 1: telefono, 2: href telefono */
				wp_kses( __( 'Se è urgente, chiamaci: <a href="tel:%2$s">%1$s</a>', 'ees' ), array( 'a' => array( 'href' => array() ) ) ),
				esc_html( ees_mod( 'phone' ) ),
				esc_attr( preg_replace( '/[^0-9+]/', '', ees_mod( 'phone' ) ) )
			);
			?>
		</p>
	</div>
	<?php
}

/**
 * Campo di testo con label, errore inline e aria-describedby.
 *
 * @param string $p     Prefisso id.
 * @param string $name  Nome.
 * @param string $label Etichetta.
 * @param string $type  Tipo input.
 * @param array  $attrs Attributi extra.
 */
function ees_form_field( $p, $name, $label, $type, $attrs = array() ) {
	$extra = '';
	foreach ( $attrs as $k => $v ) {
		$extra .= sprintf( ' %s="%s"', esc_attr( $k ), esc_attr( $v ) );
	}
	printf(
		'<div class="field" data-field><label class="field__label" for="%1$s%2$s">%3$s <span class="field__req" aria-hidden="true">*</span></label><div class="field__control"><input type="%4$s" id="%1$s%2$s" name="ees_%2$s" required maxlength="200" aria-describedby="%1$s%2$s-error"%5$s></div><p class="field__error" id="%1$s%2$s-error" data-error></p></div>',
		esc_attr( $p ),
		esc_attr( $name ),
		esc_html( $label ),
		esc_attr( $type ),
		$extra // Escapato sopra.
	);
}

/*
 * ------------------------------------------------------------------
 * Gestione invio
 * ------------------------------------------------------------------
 */
add_action( 'admin_post_ees_quote', 'ees_handle_quote' );
add_action( 'admin_post_nopriv_ees_quote', 'ees_handle_quote' );

/**
 * True se la richiesta arriva da fetch() e vuole JSON.
 */
function ees_wants_json() {
	return isset( $_SERVER['HTTP_ACCEPT'] ) && false !== strpos( sanitize_text_field( wp_unslash( $_SERVER['HTTP_ACCEPT'] ) ), 'application/json' );
}

/**
 * Risposta comune (JSON o redirect).
 *
 * @param bool  $ok     Esito.
 * @param array $errors Errori per campo.
 * @param int   $status Status HTTP.
 */
function ees_quote_respond( $ok, $errors = array(), $status = 200 ) {
	if ( ees_wants_json() ) {
		if ( $ok ) {
			wp_send_json_success( array( 'message' => __( 'Richiesta inviata.', 'ees' ) ) );
		}
		wp_send_json_error( array( 'errors' => $errors ), $status );
	}
	$return = isset( $_POST['ees_return'] ) ? esc_url_raw( wp_unslash( $_POST['ees_return'] ) ) : home_url( '/' ); // phpcs:ignore WordPress.Security.NonceVerification
	$return = wp_validate_redirect( $return, home_url( '/' ) );
	$return = add_query_arg( $ok ? 'ees_sent' : 'ees_error', '1', $return ) . '#contatto';
	wp_safe_redirect( $return );
	exit;
}

/**
 * Handler del form.
 */
function ees_handle_quote() {
	// 1. Nonce.
	if ( ! isset( $_POST['ees_nonce'] ) || ! wp_verify_nonce( sanitize_key( $_POST['ees_nonce'] ), 'ees_quote' ) ) {
		ees_quote_respond( false, array( 'form' => __( 'La sessione è scaduta. Ricarica la pagina e riprova.', 'ees' ) ), 403 );
	}

	// 2. Honeypot: i bot lo compilano. Rispondiamo "ok" senza salvare.
	if ( ! empty( $_POST['ees_website'] ) ) {
		ees_quote_respond( true );
	}

	// 3. Time-trap: invio più veloce di 3 s o token non valido = bot.
	$token = sanitize_text_field( wp_unslash( $_POST['ees_ts'] ?? '' ) );
	$parts = explode( '.', $token );
	$valid = 2 === count( $parts ) && hash_equals( substr( hash_hmac( 'sha256', $parts[0], wp_salt( 'nonce' ) ), 0, 16 ), $parts[1] );
	if ( ! $valid || ( time() - (int) $parts[0] ) < 3 ) {
		ees_quote_respond( false, array( 'form' => __( 'Invio troppo rapido. Attendi qualche secondo e riprova.', 'ees' ) ), 429 );
	}

	// 4. Rate limit: 5 invii ogni 10 minuti per IP.
	$ip  = sanitize_text_field( wp_unslash( $_SERVER['REMOTE_ADDR'] ?? '' ) );
	$key = 'ees_rl_' . md5( $ip );
	$hit = (int) get_transient( $key );
	if ( $hit >= 5 ) {
		ees_quote_respond( false, array( 'form' => __( 'Troppe richieste in poco tempo. Riprova tra qualche minuto.', 'ees' ) ), 429 );
	}
	set_transient( $key, $hit + 1, 10 * MINUTE_IN_SECONDS );

	// 5. Validazione.
	$data   = array(
		'name'    => sanitize_text_field( wp_unslash( $_POST['ees_name'] ?? '' ) ),
		'company' => sanitize_text_field( wp_unslash( $_POST['ees_company'] ?? '' ) ),
		'email'   => sanitize_email( wp_unslash( $_POST['ees_email'] ?? '' ) ),
		'type'    => sanitize_text_field( wp_unslash( $_POST['ees_type'] ?? '' ) ),
		'message' => sanitize_textarea_field( wp_unslash( $_POST['ees_message'] ?? '' ) ),
		'consent' => ! empty( $_POST['ees_consent'] ),
	);
	$errors = array();
	foreach ( array( 'name', 'company', 'message' ) as $f ) {
		if ( '' === $data[ $f ] ) {
			$errors[ $f ] = __( 'Questo campo è obbligatorio.', 'ees' );
		}
	}
	if ( ! is_email( $data['email'] ) ) {
		$errors['email'] = __( 'Inserisci un indirizzo email valido, es. nome@azienda.it.', 'ees' );
	}
	if ( ! in_array( $data['type'], ees_form_types(), true ) ) {
		$errors['type'] = __( 'Scegli il tipo di richiesta.', 'ees' );
	}
	if ( ! $data['consent'] ) {
		$errors['consent'] = __( 'Per inviare la richiesta serve il consenso al trattamento dei dati.', 'ees' );
	}

	// 6. Allegato facoltativo.
	$file_path = '';
	if ( ! empty( $_FILES['ees_file']['name'] ) ) {
		$file = $_FILES['ees_file']; // phpcs:ignore WordPress.Security.ValidatedSanitizedInput -- verificato sotto.
		if ( UPLOAD_ERR_OK !== (int) $file['error'] ) {
			$errors['file'] = __( 'Caricamento del file non riuscito. Riprova o usa ees.cloud.', 'ees' );
		} elseif ( (int) $file['size'] > EES_FORM_MAX_BYTES ) {
			$errors['file'] = __( 'Il file supera i 10 MB. Per file più pesanti usa ees.cloud.', 'ees' );
		} else {
			$check = wp_check_filetype_and_ext( $file['tmp_name'], $file['name'], ees_form_mimes() );
			if ( empty( $check['ext'] ) || empty( $check['type'] ) ) {
				$errors['file'] = __( 'Formato non supportato. Usa PDF, ZIP, JPG o PNG.', 'ees' );
			}
		}
		if ( empty( $errors ) ) {
			require_once ABSPATH . 'wp-admin/includes/file.php';
			$dir_filter = function ( $dirs ) {
				$dirs['subdir'] = '/ees-requests';
				$dirs['path']   = $dirs['basedir'] . '/ees-requests';
				$dirs['url']    = $dirs['baseurl'] . '/ees-requests';
				return $dirs;
			};
			$name_filter = function ( $file ) {
				$file['name'] = wp_generate_password( 16, false ) . '-' . sanitize_file_name( $file['name'] );
				return $file;
			};
			add_filter( 'upload_dir', $dir_filter );
			add_filter( 'wp_handle_upload_prefilter', $name_filter );
			$up = wp_handle_upload( $file, array( 'test_form' => false, 'mimes' => ees_form_mimes() ) );
			remove_filter( 'upload_dir', $dir_filter );
			remove_filter( 'wp_handle_upload_prefilter', $name_filter );
			if ( isset( $up['error'] ) ) {
				$errors['file'] = __( 'Caricamento del file non riuscito. Riprova o usa ees.cloud.', 'ees' );
			} else {
				$file_path = $up['file'];
				ees_protect_upload_dir( dirname( $file_path ) );
			}
		}
	}

	if ( $errors ) {
		ees_quote_respond( false, $errors, 422 );
	}

	// 7. Salvataggio (prima dell'email: nessuna richiesta persa).
	$post_id = wp_insert_post(
		array(
			'post_type'    => 'ees_request',
			'post_status'  => 'private',
			'post_title'   => sprintf( '%s — %s — %s', $data['company'], $data['name'], $data['type'] ),
			'post_content' => $data['message'],
		)
	);
	if ( $post_id && ! is_wp_error( $post_id ) ) {
		foreach ( array( 'name', 'company', 'email', 'type' ) as $f ) {
			update_post_meta( $post_id, '_ees_' . $f, $data[ $f ] );
		}
		update_post_meta( $post_id, '_ees_file', $file_path );
		update_post_meta( $post_id, '_ees_source', esc_url_raw( wp_unslash( $_POST['ees_return'] ?? '' ) ) );
	}

	// 8. Email al team.
	$to      = ees_mod( 'form_recipient' ) ? ees_mod( 'form_recipient' ) : get_option( 'admin_email' );
	$subject = sprintf( '[EES] %s — %s', $data['type'], $data['company'] );
	$body    = sprintf(
		"%s: %s\n%s: %s\n%s: %s\n%s: %s\n\n%s\n\n— %s",
		__( 'Nome', 'ees' ),
		$data['name'],
		__( 'Azienda', 'ees' ),
		$data['company'],
		__( 'Email', 'ees' ),
		$data['email'],
		__( 'Richiesta', 'ees' ),
		$data['type'],
		$data['message'],
		admin_url( 'post.php?action=edit&post=' . (int) $post_id )
	);
	$headers = array( 'Reply-To: ' . $data['name'] . ' <' . $data['email'] . '>' );
	wp_mail( $to, $subject, $body, $headers, $file_path ? array( $file_path ) : array() );

	ees_quote_respond( true );
}

/**
 * Impedisce l'accesso diretto agli allegati (Apache) e il listing.
 *
 * @param string $dir Cartella.
 */
function ees_protect_upload_dir( $dir ) {
	if ( ! file_exists( $dir . '/.htaccess' ) ) {
		file_put_contents( $dir . '/.htaccess', "Require all denied\nDeny from all\n" ); // phpcs:ignore WordPress.WP.AlternativeFunctions
	}
	if ( ! file_exists( $dir . '/index.php' ) ) {
		file_put_contents( $dir . '/index.php', "<?php // Silence.\n" ); // phpcs:ignore WordPress.WP.AlternativeFunctions
	}
}

/* Dettagli della richiesta nella schermata admin. */
add_action(
	'add_meta_boxes_ees_request',
	function () {
		add_meta_box(
			'ees-request',
			__( 'Dati della richiesta', 'ees' ),
			function ( $post ) {
				echo '<table class="form-table">';
				foreach ( array( 'name' => __( 'Nome', 'ees' ), 'company' => __( 'Azienda', 'ees' ), 'email' => __( 'Email', 'ees' ), 'type' => __( 'Tipo', 'ees' ), 'source' => __( 'Pagina', 'ees' ), 'file' => __( 'Allegato (percorso sul server)', 'ees' ) ) as $k => $label ) {
					printf( '<tr><th>%s</th><td>%s</td></tr>', esc_html( $label ), esc_html( (string) get_post_meta( $post->ID, '_ees_' . $k, true ) ) );
				}
				echo '</table>';
			},
			'ees_request',
			'normal',
			'high'
		);
	}
);
