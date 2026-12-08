/**
 * Scheda mostrata nell'hero: Blues Notecarrier-CX v1.7 (STM32L433 + socket M.2,
 * 4 layer, 76,2 × 38,1 mm), dal repo open hardware
 * https://github.com/blues/note-hardware (licenza MIT).
 *
 * Sorgenti usate:
 * - ODB++ (export Altium): stackup, contorno, package, componenti con altezza reale, forature
 * - Gerber dello stesso export: immagini dei layer per le texture
 *
 * Il marchio del produttore ("blues", "NOTECARRIER-CX V1.7") è tolto dalla
 * serigrafia top filtrando l'area indicata in `removeSilk`; la serigrafia bottom
 * non viene letta.
 */
export default {
	id: 'notecarrier-cx',
	title: 'Notecarrier-CX v1.7',
	description: 'Scheda MCU STM32L433 con socket M.2, 4 layer',
	repo: 'https://github.com/blues/note-hardware',
	commit: '89e497968e3f1908b7886afa43ca04dd5a1649ca',
	license: 'MIT',
	copyright: 'Copyright (c) 2019 Blues Inc',
	licenseFile: 'LICENSE',

	// Percorsi relativi alla radice del repo sorgente (--src).
	odb: 'Notecarrier-CX/v1.7/FAB/ODB/odb',
	step: 'pcb',
	gerberDir: 'Notecarrier-CX/v1.7/FAB/Gerber',
	gerberUnits: 'in',
	gerbers: {
		fcu: 'Notecarrier-CX.GTL',
		bcu: 'Notecarrier-CX.GBL',
		in1: 'Notecarrier-CX.G1',
		in2: 'Notecarrier-CX.G2',
		silk: 'Notecarrier-CX.GTO',
		mask: 'Notecarrier-CX.GTS',
	},
	// Mai letti: serigrafia bottom con marchio e codici del produttore.
	excluded: ['Notecarrier-CX.GBO'],

	// Area del marchio sulla serigrafia top (mm, origine in alto a sinistra della scheda):
	// gli oggetti di serigrafia interamente contenuti qui vengono scartati.
	removeSilk: [{ x: 51.5, y: 15.5, w: 12, h: 20 }],

	// Altezze mancanti nell'ODB++ (mm).
	heights: { J4: 1.4 },

	// Componenti in evidenza: etichetta leggibile del package.
	labels: {
		U5: 'MCU STM32L433 · LQFP-48',
		J3: 'Socket M.2 Key E',
		J4: 'Slot nano-SIM',
		J5: 'Header SWD 1,27 mm',
		P3: 'USB-C',
		P5: 'JST PH 2 pin (LiPo)',
		J1: 'JST SH 4 pin (Qwiic)',
		STANDOFF1: 'Distanziale M.2',
	},
};
