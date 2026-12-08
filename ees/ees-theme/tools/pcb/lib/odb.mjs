/**
 * Lettore ODB++ minimo (cartella estratta, unità INCH o MM).
 *
 * Legge solo ciò che serve alla scena:
 * - matrix/matrix            ordine e tipo dei layer (stackup)
 * - layers/<l>/attrlist      spessori dei dielettrici e peso del rame
 * - steps/<step>/profile     contorno della scheda
 * - steps/<step>/eda/data    package: contorno del corpo e dei pin
 * - layers/comp_+_top        componenti: posizione, rotazione, altezza, no_pop
 * - layers/drill_*           forature
 *
 * Tutte le misure in uscita sono in mm, nel sistema ODB++ (y verso l'alto).
 */
import fs from 'node:fs';
import path from 'node:path';

const MM = { INCH: 25.4, MM: 1 };

const lines = (file) => fs.readFileSync(file, 'utf8').split(/\r?\n/);
const unitsOf = (rows) => MM[(rows.find((r) => r.startsWith('UNITS=')) || 'UNITS=INCH').split('=')[1].trim()] || 25.4;

/* ------------------------------------------------------------------ geometria */

/** Arco da (x0,y0) a (x1,y1) con centro (cx,cy), orario se cw: punti intermedi. */
function arc(x0, y0, x1, y1, cx, cy, cw) {
	const r = Math.hypot(x0 - cx, y0 - cy);
	let a0 = Math.atan2(y0 - cy, x0 - cx);
	let a1 = Math.atan2(y1 - cy, x1 - cx);
	if (cw) {
		if (a1 >= a0) a1 -= 2 * Math.PI;
	} else if (a1 <= a0) a1 += 2 * Math.PI;
	if (Math.abs(x0 - x1) < 1e-9 && Math.abs(y0 - y1) < 1e-9) a1 = a0 + (cw ? -2 : 2) * Math.PI;
	const steps = Math.max(2, Math.ceil(Math.abs(a1 - a0) / (Math.PI / 12)));
	const out = [];
	for (let i = 1; i <= steps; i++) {
		const t = a0 + ((a1 - a0) * i) / steps;
		out.push([cx + r * Math.cos(t), cy + r * Math.sin(t)]);
	}
	return out;
}

const circle = (cx, cy, r, n = 16) => Array.from({ length: n }, (_, i) => [cx + r * Math.cos((i / n) * 2 * Math.PI), cy + r * Math.sin((i / n) * 2 * Math.PI)]);

/**
 * Legge una forma (RC, CR, SQ, CT…CE) a partire dalla riga i.
 * Restituisce { polys: [{ pts, hole }], next } con i punti già in mm.
 */
function readShape(rows, i, k) {
	const t = rows[i].trim().split(/\s+/);
	const n = t.slice(1).map(Number);
	if (t[0] === 'RC') {
		const [x, y, w, h] = n.map((v) => v * k);
		return { polys: [{ pts: [[x, y], [x + w, y], [x + w, y + h], [x, y + h]], hole: false }], next: i + 1 };
	}
	if (t[0] === 'CR') return { polys: [{ pts: circle(n[0] * k, n[1] * k, n[2] * k), hole: false }], next: i + 1 };
	if (t[0] === 'SQ') {
		const [x, y, s] = n.map((v) => v * k);
		return { polys: [{ pts: [[x - s, y - s], [x + s, y - s], [x + s, y + s], [x - s, y + s]], hole: false }], next: i + 1 };
	}
	if (t[0] === 'CT') {
		const polys = [];
		let cur = null;
		let j = i + 1;
		for (; j < rows.length; j++) {
			const r = rows[j].trim().split(/\s+/);
			if (r[0] === 'CE') {
				j++;
				break;
			}
			const v = r.slice(1, 5).map(Number);
			if (r[0] === 'OB') {
				cur = { pts: [[v[0] * k, v[1] * k]], hole: r[3] === 'H' };
				polys.push(cur);
			} else if (r[0] === 'OS') cur.pts.push([v[0] * k, v[1] * k]);
			else if (r[0] === 'OC') {
				const [x0, y0] = cur.pts[cur.pts.length - 1];
				cur.pts.push(...arc(x0, y0, v[0] * k, v[1] * k, v[2] * k, v[3] * k, r[5] === 'Y'));
			}
		}
		for (const p of polys) {
			const a = p.pts[0];
			const b = p.pts[p.pts.length - 1];
			if (p.pts.length > 1 && Math.hypot(a[0] - b[0], a[1] - b[1]) < 1e-6) p.pts.pop();
		}
		return { polys, next: j };
	}
	return { polys: [], next: i + 1 };
}

/* ------------------------------------------------------------------ matrice e stackup */

export function readMatrix(root) {
	const rows = lines(path.join(root, 'matrix/matrix'));
	const out = [];
	let cur = null;
	for (const raw of rows) {
		const r = raw.trim();
		if (/^LAYER\s*\{/.test(r)) cur = {};
		else if (r === '}' && cur) {
			out.push(cur);
			cur = null;
		} else if (cur && r.includes('=')) {
			const [k, ...v] = r.split('=');
			cur[k.trim()] = v.join('=').trim();
		}
	}
	return out.filter((l) => l.CONTEXT === 'BOARD').sort((a, b) => Number(a.ROW) - Number(b.ROW));
}

function attrs(file) {
	if (!fs.existsSync(file)) return {};
	const rows = lines(file);
	const k = unitsOf(rows);
	const o = { _k: k };
	for (const r of rows) {
		const m = r.match(/^\.(\w+)\s*=\s*(.*)$/);
		if (m && !(m[1] in o && m[2] === '')) o[m[1]] = m[2].trim();
	}
	return o;
}

/** Stackup fisico dall'alto: rame (spessore da oz), dielettrici (spessore da attributo). */
export function readStackup(root, step) {
	const matrix = readMatrix(root);
	const out = [];
	for (const l of matrix) {
		if (!['SIGNAL', 'POWER_GROUND', 'MIXED', 'DIELECTRIC', 'SOLDER_MASK', 'SILK_SCREEN'].includes(l.TYPE)) continue;
		const a = attrs(path.join(root, 'steps', step, 'layers', l.NAME.toLowerCase(), 'attrlist'));
		let thickness = null;
		if (l.TYPE === 'DIELECTRIC' && a.layer_dielectric) thickness = Number(a.layer_dielectric) * a._k;
		if (['SIGNAL', 'POWER_GROUND', 'MIXED'].includes(l.TYPE) && a.copper_weight) thickness = Number(a.copper_weight) * 0.0348;
		if (l.TYPE === 'SOLDER_MASK' && a.layer_dielectric) thickness = Number(a.layer_dielectric) * a._k;
		out.push({
			name: l.NAME.toLowerCase(),
			type: l.TYPE.toLowerCase(),
			dielectric: l.DIELECTRIC_TYPE ? l.DIELECTRIC_TYPE.toLowerCase() : undefined,
			material: l.DIELECTRIC_NAME || undefined,
			thickness: thickness === null ? null : Math.round(thickness * 1000) / 1000,
			copperOz: a.copper_weight ? Math.round(Number(a.copper_weight) * 100) / 100 : undefined,
		});
	}
	return out;
}

/* ------------------------------------------------------------------ profilo */

export function readProfile(root, step) {
	const rows = lines(path.join(root, 'steps', step, 'profile'));
	const k = unitsOf(rows);
	const i = rows.findIndex((r) => r.startsWith('S '));
	const start = rows.findIndex((r, j) => j > i && r.trim().startsWith('OB'));
	const { polys } = readShape(['CT', ...rows.slice(start)], 0, k);
	return polys.filter((p) => !p.hole).sort((a, b) => b.pts.length - a.pts.length)[0].pts;
}

/* ------------------------------------------------------------------ package e componenti */

export function readPackages(root, step) {
	const rows = lines(path.join(root, 'steps', step, 'eda/data'));
	const k = unitsOf(rows);
	const pkgs = [];
	let pkg = null;
	let target = null;
	for (let i = 0; i < rows.length; ) {
		const r = rows[i].trim();
		const t = r.split(/\s+/);
		if (t[0] === 'PKG') {
			pkg = { name: t[1], body: [], pins: [] };
			pkgs.push(pkg);
			target = pkg.body;
			i++;
		} else if (t[0] === 'PIN' && pkg) {
			const pin = { name: t[1], x: Number(t[3]) * k, y: Number(t[4]) * k, polys: [] };
			pkg.pins.push(pin);
			target = pin.polys;
			i++;
		} else if (pkg && ['RC', 'CR', 'SQ', 'CT'].includes(t[0])) {
			const s = readShape(rows, i, k);
			target.push(...s.polys);
			i = s.next;
		} else {
			if (t[0] === 'FGR' || t[0] === 'NET' || t[0] === 'SNT') target = null;
			i++;
		}
	}
	return pkgs;
}

export function readComponents(root, step, side = 'top') {
	const file = path.join(root, 'steps', step, 'layers', side === 'top' ? 'comp_+_top' : 'comp_+_bot', 'components');
	if (!fs.existsSync(file)) return [];
	const rows = lines(file);
	const k = unitsOf(rows);
	const names = {};
	for (const r of rows) {
		const m = r.match(/^@(\d+)\s+(\S+)/);
		if (m) names[m[1]] = m[2];
	}
	const comps = [];
	let cur = null;
	for (const r of rows) {
		const t = r.trim().split(/\s+/);
		if (t[0] === 'CMP') {
			const [head, attrStr = ''] = r.split(';');
			const h = head.trim().split(/\s+/);
			const at = {};
			for (const kv of attrStr.split(',')) {
				const [id, val] = kv.split('=');
				if (names[id?.trim()]) at[names[id.trim()]] = val === undefined ? true : val;
			}
			cur = {
				pkg: Number(h[1]),
				x: Number(h[2]) * k,
				y: Number(h[3]) * k,
				rot: Number(h[4]),
				mirror: h[5] === 'M',
				ref: h[6],
				part: h.slice(7).join(' '),
				height: at['.comp_height'] !== undefined ? Number(at['.comp_height']) * k : null,
				noPop: Boolean(at['.no_pop']),
				toeprints: [],
				props: {},
			};
			comps.push(cur);
		} else if (t[0] === 'PRP' && cur) {
			cur.props[t[1]] = r.slice(r.indexOf(t[1]) + t[1].length).trim().replace(/^'|'$/g, '');
		} else if (t[0] === 'TOP' && cur) {
			cur.toeprints.push({ pin: Number(t[1]), x: Number(t[2]) * k, y: Number(t[3]) * k, name: t[9] });
		}
	}
	return comps;
}

/* ------------------------------------------------------------------ forature */

export function readDrills(root, step) {
	const dir = path.join(root, 'steps', step, 'layers');
	const out = [];
	for (const name of fs.readdirSync(dir).filter((n) => n.startsWith('drill'))) {
		const rows = lines(path.join(dir, name, 'features'));
		const k = unitsOf(rows);
		const sym = {};
		for (const r of rows) {
			const m = r.match(/^\$(\d+)\s+r([\d.]+)/);
			if (m) sym[m[1]] = (Number(m[2]) / 1000) * k; // diametro: mils (INCH) o µm (MM)
		}
		const plated = !/non-plated/i.test(name);
		for (const r of rows) {
			const t = r.trim().split(/\s+/);
			if (t[0] === 'P') out.push({ x: Number(t[1]) * k, y: Number(t[2]) * k, d: sym[t[3]], plated });
			else if (t[0] === 'L') out.push({ x: Number(t[1]) * k, y: Number(t[2]) * k, x2: Number(t[3]) * k, y2: Number(t[4]) * k, d: sym[t[5]], plated });
		}
	}
	return out;
}
