import { defineConfig } from 'vite';
import { resolve } from 'node:path';

// Bundle del tema: output a nome fisso in assets/build (cache busting via filemtime in PHP).
export default defineConfig({
	base: './',
	publicDir: false,
	build: {
		outDir: 'assets/build',
		emptyOutDir: true,
		target: 'es2020',
		cssCodeSplit: true,
		modulePreload: { polyfill: false },
		rollupOptions: {
			input: {
				main: resolve(__dirname, 'src/js/main.js'),
				hero: resolve(__dirname, 'src/js/hero.js'),
				editor: resolve(__dirname, 'src/css/editor.css'),
			},
			output: {
				entryFileNames: '[name].js',
				chunkFileNames: 'chunks/[name]-[hash].js',
				assetFileNames: (info) => (info.names?.[0]?.endsWith('.css') ? '[name][extname]' : 'chunks/[name]-[hash][extname]'),
			},
		},
	},
});
