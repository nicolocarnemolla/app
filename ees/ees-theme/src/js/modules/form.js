/**
 * Form preventivo: validazione inline, drag & drop dell'allegato,
 * invio asincrono con feedback (caricamento, errori per campo, conferma).
 * Senza JS il form invia comunque (POST classico + redirect).
 */

const MAX_BYTES = 10 * 1024 * 1024;
const ALLOWED = /\.(pdf|zip|jpe?g|png)$/i;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export function initForms() {
	document.querySelectorAll('[data-quote-form]').forEach(setupForm);
}

function setupForm(form) {
	const t = (window.EES && window.EES.i18n) || {};
	const summary = form.querySelector('[data-form-summary]');
	const summaryText = form.querySelector('[data-form-summary-text]');
	const status = form.querySelector('[data-form-status]');
	const submit = form.querySelector('[data-submit]');
	const submitLabel = form.querySelector('[data-submit-label]');
	const success = form.nextElementSibling?.matches('[data-form-success]') ? form.nextElementSibling : null;
	const fileInput = form.querySelector('input[type="file"]');
	const fileName = form.querySelector('[data-file-name]');
	const fileDefault = fileName?.textContent;

	const fieldOf = (input) => input.closest('[data-field]');
	const errorOf = (input) => fieldOf(input)?.querySelector('[data-error]');

	function setError(input, message) {
		const field = fieldOf(input);
		const error = errorOf(input);
		if (!field || !error) return;
		field.classList.toggle('is-invalid', Boolean(message));
		field.classList.toggle('is-valid', !message && input.value !== '' && input.type !== 'checkbox' && input.type !== 'file');
		input.setAttribute('aria-invalid', message ? 'true' : 'false');
		error.textContent = message || '';
	}

	function validate(input) {
		let message = '';
		if (input.type === 'checkbox') {
			if (input.required && !input.checked) message = t.consent;
		} else if (input.type === 'file') {
			const file = input.files && input.files[0];
			if (file && file.size > MAX_BYTES) message = t.fileSize;
			else if (file && !ALLOWED.test(file.name)) message = t.fileType;
		} else if (input.required && !input.value.trim()) {
			message = t.required;
		} else if (input.type === 'email' && input.value && !EMAIL.test(input.value.trim())) {
			message = t.email;
		}
		setError(input, message);
		return !message;
	}

	const inputs = [...form.querySelectorAll('input:not([type="hidden"]):not([name="ees_website"]), select, textarea')];

	inputs.forEach((input) => {
		// Errore mostrato all'uscita dal campo, poi aggiornato in tempo reale.
		input.addEventListener('blur', () => input.type !== 'file' && (input.value || fieldOf(input)?.classList.contains('is-invalid')) && validate(input));
		input.addEventListener('input', () => fieldOf(input)?.classList.contains('is-invalid') && validate(input));
		input.addEventListener('change', () => (input.type === 'checkbox' || input.type === 'file' || input.tagName === 'SELECT') && validate(input));
	});

	/* Allegato: nome file e drag & drop. */
	if (fileInput) {
		const drop = form.querySelector('.file-drop');
		const showName = () => {
			const file = fileInput.files && fileInput.files[0];
			fileName.textContent = file ? `${file.name} (${(file.size / 1024 / 1024).toFixed(1)} MB)` : fileDefault;
		};
		fileInput.addEventListener('change', showName);
		['dragenter', 'dragover'].forEach((ev) =>
			drop.addEventListener(ev, (e) => {
				e.preventDefault();
				drop.classList.add('is-dragover');
			})
		);
		['dragleave', 'drop'].forEach((ev) => drop.addEventListener(ev, () => drop.classList.remove('is-dragover')));
		drop.addEventListener('drop', (e) => {
			e.preventDefault();
			if (e.dataTransfer?.files?.length) {
				fileInput.files = e.dataTransfer.files;
				showName();
				validate(fileInput);
			}
		});
	}

	function showSummary(message) {
		summaryText.textContent = message;
		summary.hidden = false;
		summary.focus();
	}

	function setLoading(on) {
		submit.disabled = on;
		submit.classList.toggle('is-loading', on);
		submit.setAttribute('aria-busy', String(on));
		if (submitLabel) {
			submitLabel.dataset.label ||= submitLabel.textContent;
			submitLabel.textContent = on ? t.sending : submitLabel.dataset.label;
		}
		if (status) status.textContent = on ? t.sending : '';
	}

	form.addEventListener('submit', async (e) => {
		e.preventDefault();
		summary.hidden = true;

		const invalid = inputs.filter((input) => !validate(input));
		if (invalid.length) {
			showSummary(`${t.fixErrors} (${invalid.length})`);
			invalid[0].focus();
			return;
		}

		setLoading(true);
		try {
			const res = await fetch(form.action, {
				method: 'POST',
				body: new FormData(form),
				headers: { Accept: 'application/json' },
				credentials: 'same-origin',
			});
			const json = await res.json().catch(() => null);
			if (res.ok && json && json.success) {
				form.classList.add('is-sent');
				form.reset();
				if (success) {
					success.hidden = false;
					success.focus();
				}
				return;
			}
			const errors = (json && json.data && json.data.errors) || {};
			let firstField = null;
			Object.entries(errors).forEach(([key, message]) => {
				const input = form.querySelector(`[name="ees_${key}"]`);
				if (input) {
					setError(input, message);
					firstField ||= input;
				}
			});
			showSummary(errors.form || (firstField ? t.fixErrors : t.error));
			firstField?.focus();
		} catch {
			showSummary(t.error);
		} finally {
			setLoading(false);
		}
	});
}
