#!/usr/bin/env node
/**
 * Pipeline PCB per l'hero: da un progetto open hardware reale (ODB++ + Gerber)
 * a texture e JSON leggeri per il browser. Si esegue in build, mai nel browser.
 *
 *   node tools/pcb/build-pcb.mjs --src /percorso/note-hardware [--board notecarrier-cx]
 *
 * Dall'ODB++: stackup, contorno, componenti (contorno reale del package estruso per
 * l'altezza .comp_height, pin), forature. Dai Gerber dello stesso export: immagini
 * dei layer (rame, serigrafia, solder mask) per le texture.
 *
 * Output in assets/pcb/:
 *   board.json          contorno, stackup, layer, componenti, forature (mm, y verso il basso)
 *   tex-a(-sm).webp     R = rame top (tracce e pad), G = rame top (piani), B = serigrafia
 *   tex-b(-sm).webp     R = aperture solder mask, G = rame bottom, B = layer interni
 *   board-top.svg       vista "CAM" del lato top (fallback statico, immagine OG)
 *   layer-*.svg         un SVG per layer (stack esploso senza WebGL)
 *   pattern.svg         motivo del rame per la transizione tra pagine
 *   LICENSE-*.txt, NOTICE.txt
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';
import { read, plot, renderLayers, stringifySvg } from '@tracespace/core';
import { readStackup, readProfile, readPackages, readComponents, readDrills } from './lib/odb.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const outDir = path.resolve(here, '../../assets/pcb');

const argv = process.argv.slice(2);
const arg = (name, dflt) => {
	const i = argv.indexOf(`--${name}`);
	return i >= 0 ? argv[i + 1] : dflt;
};
const src = arg('src') && path.resolve(arg('src'));
if (!src || !fs.existsSync(src)) {
	console.error('Uso: node tools/pcb/build-pcb.mjs --src <clone di blues/note-hardware> [--board notecarrier-cx]');
	process.exit(1);
}
const cfg = (await import(`./boards/${arg('board', 'notecarrier-cx')}.mjs`)).default;

const C = { blue: '#0364fb', navy: '#00055f', sky: '#8ac8f8', white: '#ffffff' };
const r2 = (v) => Math.round(v * 100) / 100;
const r3 = (v) => Math.round(v * 1000) / 1000;

/* ------------------------------------------------------------------ ODB++ */

const odb = path.join(src, cfg.odb);
const stackup = readStackup(odb, cfg.step);
const profile = readProfile(odb, cfg.step);
const packages = readPackages(odb, cfg.step);
const comps = readComponents(odb, cfg.step, 'top');
const drillsOdb = readDrills(odb, cfg.step);

const pxs = profile.map((p) => p[0]);
const pys = profile.map((p) => p[1]);
const B = { minX: Math.min(...pxs), maxX: Math.max(...pxs), minY: Math.min(...pys), maxY: Math.max(...pys) };
B.w = B.maxX - B.minX;
B.h = B.maxY - B.minY;
// Coordinate scheda: mm, origine in alto a sinistra, y verso il basso (come lo schermo).
const toBoard = ([x, y]) => [r3(x - B.minX), r3(B.maxY - y)];
const thickness = r3(stackup.reduce((s, l) => s + (l.thickness || 0), 0));

/* ------------------------------------------------------------------ Gerber → SVG */

const gk = cfg.gerberUnits === 'in' ? 25.4 : 1;
const dec = gk === 1 ? 2 : 4;
const round = (s) => s.replace(new RegExp(`(-?\\d+\\.\\d{${dec}})\\d+`, 'g'), '$1');
// viewBox nelle unità Gerber (y dell'SVG = -y Gerber), allineato al profilo ODB++
const viewBox = [B.minX / gk, -B.maxY / gk, B.w / gk, B.h / gk].map((v) => +v.toFixed(6)).join(' ');
const outlineSvgD = 'M' + profile.map(([x, y]) => `${+(x / gk).toFixed(dec)} ${+(-y / gk).toFixed(dec)}`).join('L') + 'Z';

for (const f of Object.values(cfg.gerbers)) if (cfg.excluded.includes(f)) throw new Error(`File escluso richiesto: ${f}`);
const gpaths = Object.fromEntries(Object.entries(cfg.gerbers).map(([k, f]) => [k, path.join(src, cfg.gerberDir, f)]));
const readResult = await read(Object.values(gpaths));
const plotted = plot(readResult);
fixVectorLines(plotted);
const idOf = Object.fromEntries(Object.entries(cfg.gerbers).map(([k, f]) => [k, readResult.layers.find((l) => l.filename === f).id]));

/** Bounding box (unità Gerber, y Gerber) di un oggetto del plot tree. */
function bboxOf(node) {
	const b = [Infinity, Infinity, -Infinity, -Infinity];
	const add = (x, y) => {
		b[0] = Math.min(b[0], x);
		b[1] = Math.min(b[1], y);
		b[2] = Math.max(b[2], x);
		b[3] = Math.max(b[3], y);
	};
	const walk = (n) => {
		if (Array.isArray(n)) {
			if (n.length === 2 && typeof n[0] === 'number' && typeof n[1] === 'number') add(n[0], n[1]);
			else n.forEach(walk);
		} else if (n && typeof n === 'object') {
			if (typeof n.cx === 'number' && typeof n.r === 'number') {
				add(n.cx - n.r, n.cy - n.r);
				add(n.cx + n.r, n.cy + n.r);
			}
			Object.values(n).forEach(walk);
		}
	};
	walk(node);
	return b;
}

// Marchio del produttore: via dalla serigrafia gli oggetti interamente nelle aree indicate.
const silkTree = plotted.plotTreesById[idOf.silk];
const before = silkTree.children.length;
silkTree.children = silkTree.children.filter((child) => {
	const [x0, y0, x1, y1] = bboxOf(child).map((v) => v * gk);
	const bx0 = x0 - B.minX;
	const bx1 = x1 - B.minX;
	const by0 = B.maxY - y1;
	const by1 = B.maxY - y0;
	return !cfg.removeSilk.some((r) => bx0 >= r.x && bx1 <= r.x + r.w && by0 >= r.y && by1 <= r.y + r.h);
});
const removedSilk = before - silkTree.children.length;

/** Render di un layer, con un filtro facoltativo sugli oggetti del plot tree. */
function inner(key, filter) {
	const id = idOf[key];
	const tree = plotted.plotTreesById[id];
	const only = { ...plotted, layers: plotted.layers.filter((l) => l.id === id), plotTreesById: { [id]: filter ? { ...tree, children: tree.children.filter(filter) } : tree } };
	const svg = stringifySvg(renderLayers(only).rendersById[id]);
	return round(svg.replace(/^<svg[^>]*>/, '').replace(/<\/svg>\s*$/, ''));
}
// Rame: i piani (regioni ampie) separati da tracce e pad, così si possono attenuare.
const areaOf = (n) => {
	const [x0, y0, x1, y1] = bboxOf(n);
	return (x1 - x0) * (y1 - y0) * gk * gk;
};
const isPlane = (n) => n.type === 'imageRegion' && areaOf(n) > 6;
const L = {
	fcu: inner('fcu', (n) => !isPlane(n)),
	fcuPlane: inner('fcu', isPlane),
	bcu: inner('bcu'),
	inner: inner('in1') + inner('in2'),
	silk: inner('silk'),
	mask: inner('mask'),
};

// Attributi di base come in tracespace: riempimento e tratto da currentColor, tratto 0 salvo dove indicato.
const ROOT = 'fill-rule="evenodd" clip-rule="evenodd" fill="currentColor" stroke="currentColor" stroke-width="0" stroke-linecap="round" stroke-linejoin="round"';
const svgDoc = (body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${viewBox}" ${ROOT}>${body}</svg>`;

/* ------------------------------------------------------------------ forature */

const drills = drillsOdb.map((h) => {
	const [x, y] = toBoard([h.x, h.y]);
	const o = { x: r2(x), y: r2(y), d: r3(h.d), plated: h.plated };
	if (h.x2 !== undefined) [o.x2, o.y2] = toBoard([h.x2, h.y2]).map(r2);
	return o;
});
const sw = (mm) => +(mm / gk).toFixed(dec);
const drillSvg = drillsOdb
	.map((h) =>
		h.x2 === undefined
			? `<circle cx="${sw(h.x)}" cy="${sw(-h.y)}" r="${sw(h.d / 2)}"/>`
			: `<path d="M${sw(h.x)} ${sw(-h.y)}L${sw(h.x2)} ${sw(-h.y2)}" stroke-width="${sw(h.d)}" fill="none"/>`
	)
	.join('');

/* ------------------------------------------------------------------ texture */

async function mask(body, w, h) {
	const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="${viewBox}" preserveAspectRatio="none" color="#fff" ${ROOT}>${body}</svg>`;
	return sharp(Buffer.from(svg)).ensureAlpha().extractChannel(3).raw().toBuffer();
}

async function packRgb(bodies, w, h, file) {
	const ch = await Promise.all(bodies.map((b) => mask(b, w, h)));
	const buf = Buffer.alloc(w * h * 3);
	for (let i = 0; i < w * h; i++) {
		buf[i * 3] = ch[0][i];
		buf[i * 3 + 1] = ch[1][i];
		buf[i * 3 + 2] = ch[2][i];
	}
	await sharp(buf, { raw: { width: w, height: h, channels: 3 } }).webp({ lossless: true, effort: 6 }).toFile(path.join(outDir, file));
	return file;
}

fs.rmSync(outDir, { recursive: true, force: true });
fs.mkdirSync(outDir, { recursive: true });
const textures = {};
for (const [k, longSide] of Object.entries({ lg: 2048, sm: 1024 })) {
	// lato lungo fisso, lato corto a potenza di 2: mipmap anche su WebGL1
	const w = B.w >= B.h ? longSide : 2 ** Math.round(Math.log2((longSide * B.w) / B.h));
	const h = B.w >= B.h ? 2 ** Math.round(Math.log2((longSide * B.h) / B.w)) : longSide;
	const sfx = k === 'lg' ? '' : '-sm';
	textures[k] = {
		size: [w, h],
		a: await packRgb([L.fcu, L.fcuPlane, L.silk], w, h, `tex-a${sfx}.webp`),
		b: await packRgb([L.mask, L.bcu, L.inner], w, h, `tex-b${sfx}.webp`),
	};
}

/* ------------------------------------------------------------------ componenti */

const KINDS = [
	[/^U/, 'ic', 'Circuito integrato'],
	[/^C/, 'capacitor', 'Condensatore'],
	[/^R/, 'resistor', 'Resistenza'],
	[/^LD/, 'led', 'LED'],
	[/^L/, 'inductor', 'Induttore'],
	[/^TVS|^D/, 'protection', 'Diodo / protezione ESD'],
	[/^[JP]/, 'connector', 'Connettore'],
	[/^S\d/, 'switch', 'Pulsante / deviatore'],
	[/^Y/, 'crystal', 'Quarzo'],
	[/^STANDOFF/, 'mechanical', 'Distanziale'],
];

/** Riduce un poligono a max n punti (passo regolare) e lo porta in coordinate scheda. */
const place = (pts, c, n = 24) => {
	const t = (-c.rot * Math.PI) / 180; // ODB++: rotazione oraria
	const step = Math.max(1, Math.ceil(pts.length / n));
	return pts
		.filter((_, i) => i % step === 0)
		.map(([lx, ly]) => toBoard([c.x + lx * Math.cos(t) - ly * Math.sin(t), c.y + lx * Math.sin(t) + ly * Math.cos(t)]))
		.map(([x, y]) => [r2(x), r2(y)]);
};

const components = comps
	.filter((c) => !c.noPop && !c.mirror)
	.map((c) => {
		const pkg = packages[c.pkg];
		const z = cfg.heights[c.ref] ?? c.height ?? 0;
		const body = pkg.body.filter((p) => !p.hole).sort((a, b) => b.pts.length - a.pts.length)[0];
		const [, kind, label] = KINDS.find(([re]) => re.test(c.ref)) || [null, 'other', 'Componente'];
		const [x, y] = toBoard([c.x, c.y]);
		return {
			ref: c.ref,
			part: c.part,
			pkg: pkg.name,
			kind,
			label: cfg.labels[c.ref] || label,
			x: r2(x),
			y: r2(y),
			z: r3(z),
			body: body ? place(body.pts, c) : [],
			// pin come rettangoli (4 punti) dal loro ingombro nel package
			pins: pkg.pins
				.map((p) => {
					const pts = p.polys.flatMap((q) => q.pts);
					if (!pts.length) return null;
					const xs = pts.map((q) => q[0]);
					const ys = pts.map((q) => q[1]);
					const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
					return place([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], c);
				})
				.filter(Boolean),
		};
	})
	.filter((c) => c.z > 0 && c.body.length >= 3);


// Componenti in pianta: corpo navy con bordo azzurro, pin azzurri (più alti = bordo più marcato).
const sv = ([x, y]) => `${+((x + B.minX) / gk).toFixed(dec)} ${+((y - B.maxY) / gk).toFixed(dec)}`;
const poly = (pts) => `M${pts.map(sv).join('L')}Z`;
const compSvg =
	`<g fill="${C.sky}" opacity=".7"><path d="${components.flatMap((c) => c.pins.map(poly)).join('')}"/></g>` +
	`<g fill="${C.navy}" stroke="${C.sky}" stroke-width="${sw(0.12)}">${components
		.slice()
		.sort((a, b) => a.z - b.z)
		.map((c) => `<path d="${poly(c.body)}"/>`)
		.join('')}</g>`;

/* ------------------------------------------------------------------ SVG a colori */

const board = `<path d="${outlineSvgD}"/>`;
const write = (file, data) => fs.writeFileSync(path.join(outDir, file), data);

// Vista CAM del lato top: fallback statico dell'hero e base per l'immagine OG.
write(
	'board-top.svg',
	svgDoc(
		`<g color="${C.blue}" opacity=".1">${board}</g>` +
			`<g color="${C.blue}" opacity=".38">${L.fcuPlane}</g>` +
			`<g color="${C.blue}">${L.fcu}</g>` +
			`<g color="${C.white}">${L.silk}</g>` +
			`<g fill="${C.navy}" stroke="${C.sky}" stroke-width="${sw(0.12)}">${drillSvg}</g>` +
			`<g fill="none" stroke="${C.sky}" stroke-width="${sw(0.2)}">${board}</g>` +
			compSvg
	)
);

// Un SVG per layer, per lo stack esploso senza WebGL.
const layerSvgs = {
	silk: `<g color="${C.white}">${L.silk}</g>`,
	mask: `<defs><mask id="m"><path d="${outlineSvgD}" fill="#fff"/><g color="#000">${L.mask}</g></mask></defs><path d="${outlineSvgD}" fill="${C.sky}" fill-opacity=".16" mask="url(#m)"/>`,
	fcu: `<g color="${C.blue}" opacity=".38">${L.fcuPlane}</g><g color="${C.blue}">${L.fcu}</g>`,
	drill: `<g fill="${C.navy}" stroke="${C.sky}" stroke-width="${sw(0.15)}">${drillSvg}</g>`,
	core: `<path d="${outlineSvgD}" fill="${C.navy}" stroke="${C.sky}" stroke-width="${sw(0.2)}"/><g color="${C.sky}" opacity=".18">${L.inner}</g>`,
	bcu: `<g color="${C.sky}" opacity=".35">${L.bcu}</g>`,
	comp: compSvg,
};
for (const [k, body] of Object.entries(layerSvgs)) write(`layer-${k}.svg`, svgDoc(body));

// Motivo per la transizione tra pagine: tracce del rame top attorno all'MCU, blu tenue.
const mcu = comps.find((c) => c.ref === 'U5') || { x: B.minX + B.w / 2, y: B.minY + B.h / 2 };
const tile = { w: 28, h: 20 };
const tileBox = [(mcu.x - tile.w / 2) / gk, -(mcu.y + tile.h / 2) / gk, tile.w / gk, tile.h / gk].map((v) => +v.toFixed(5)).join(' ');
write(
	'pattern.svg',
	`<svg xmlns="http://www.w3.org/2000/svg" viewBox="${tileBox}" width="${tile.w * 16}" height="${tile.h * 16}" ${ROOT}><g color="${C.blue}" opacity=".2">${L.fcu}</g></svg>`
);

/* ------------------------------------------------------------------ JSON */

const cu = stackup.filter((l) => l.type === 'signal');
const core = stackup.filter((l) => l.type === 'dielectric');
const num = (v) => String(r3(v)).replace('.', ',');
const layers = [
	{ id: 'components', name: 'Componenti', note: `${components.length} SMD · altezze ODB++` },
	{ id: 'silk', name: 'Serigrafia', note: 'designatori e marcature' },
	{ id: 'mask', name: 'Solder mask', note: `${num(stackup.find((l) => l.name === 'top_solder')?.thickness || 0.01)} mm` },
	{ id: 'fcu', name: 'Rame top', note: `${num(cu[0].copperOz)} oz · ${num(cu[0].thickness)} mm` },
	{ id: 'drill', name: 'Forature', note: `${drills.length} fori · Ø min ${num(Math.min(...drills.map((d) => d.d)))} mm` },
	{ id: 'core', name: 'Dielettrico', note: `FR-4 ${num(core.reduce((a, l) => a + l.thickness, 0))} mm · 2 layer interni` },
	{ id: 'bcu', name: 'Rame bottom', note: `${num(cu[cu.length - 1].copperOz)} oz · ${num(cu[cu.length - 1].thickness)} mm` },
];

const modified = new Date().toISOString().slice(0, 10);
const json = {
	source: { title: cfg.title, description: cfg.description, repo: cfg.repo, commit: cfg.commit, license: cfg.license, copyright: cfg.copyright, modified },
	size: [r2(B.w), r2(B.h)],
	thickness,
	stackup,
	outline: profile.map(toBoard).map(([x, y]) => [r2(x), r2(y)]),
	layers,
	components,
	drills,
	textures,
};
write('board.json', JSON.stringify(json));

/* ------------------------------------------------------------------ licenza */

fs.copyFileSync(path.join(src, cfg.licenseFile), path.join(outDir, `LICENSE-${cfg.license}.txt`));
write(
	'NOTICE.txt',
	`Scheda mostrata nell'hero del tema EES

Progetto: ${cfg.title} (${cfg.description})
Fonte:    ${cfg.repo} (commit ${cfg.commit})
Licenza:  ${cfg.license}, testo completo in LICENSE-${cfg.license}.txt
${cfg.copyright}

Modificato il ${modified} da EES - Electronic Engineering Service:
- letti dall'ODB++ stackup, contorno, package, componenti (con altezza) e forature;
- convertiti in texture e SVG i layer rame, serigrafia top e solder mask dei Gerber;
- ricolorati i layer nei colori del brand EES;
- tolti il marchio e il nome del prodotto dalla serigrafia top; la serigrafia
  bottom non è usata;
- i componenti sono volumi semplici (contorno del package estruso per l'altezza),
  non i modelli 3D originali.

Il progetto è usato solo come illustrazione tecnica; EES non è affiliata con il
produttore e non ne usa il marchio.
`
);

const kb = (f) => (fs.statSync(path.join(outDir, f)).size / 1024).toFixed(1) + ' KB';
console.log(`Scheda ${cfg.title}: ${r2(B.w)} × ${r2(B.h)} × ${thickness} mm, ${components.length} componenti, ${drills.length} fori, ${removedSilk} oggetti di serigrafia rimossi (marchio)`);
for (const f of fs.readdirSync(outDir).sort()) console.log('  ' + f.padEnd(22) + kb(f));

/* ------------------------------------------------------------------ correzioni */

/**
 * Correzione per @tracespace 5.0.0-alpha: nei macro aperture la primitiva "vector line"
 * (codice 20) viene allargata lungo la linea invece che in perpendicolare e diventa un
 * poligono di area nulla. Riconosco quei poligoni (4 punti allineati) e li ricostruisco.
 */
function fixVectorLines(result) {
	const fixPolygon = (shape) => {
		const p = shape.points;
		if (!p || p.length !== 4) return;
		const area = p.reduce((a, q, i) => a + q[0] * p[(i + 1) % 4][1] - p[(i + 1) % 4][0] * q[1], 0);
		if (Math.abs(area) > 1e-12) return;
		const A = [(p[0][0] + p[3][0]) / 2, (p[0][1] + p[3][1]) / 2];
		const Bp = [(p[1][0] + p[2][0]) / 2, (p[1][1] + p[2][1]) / 2];
		const h = Math.hypot(p[0][0] - p[3][0], p[0][1] - p[3][1]) / 2;
		if (!h) return;
		const n = [-(p[0][1] - p[3][1]) / 2, (p[0][0] - p[3][0]) / 2];
		shape.points = [
			[A[0] + n[0], A[1] + n[1]],
			[Bp[0] + n[0], Bp[1] + n[1]],
			[Bp[0] - n[0], Bp[1] - n[1]],
			[A[0] - n[0], A[1] - n[1]],
		];
	};
	const walk = (node) => {
		if (!node || typeof node !== 'object') return;
		if (node.type === 'layeredShape') node.shapes.forEach((s) => s.type === 'polygon' && fixPolygon(s));
		for (const v of Object.values(node)) {
			if (Array.isArray(v)) v.forEach(walk);
			else if (v && typeof v === 'object') walk(v);
		}
	};
	Object.values(result.plotTreesById).forEach(walk);
}
