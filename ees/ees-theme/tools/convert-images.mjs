// Converte le immagini estratte da ees.it (../assets/scraped) in .webp per il tema.
// - settori (.avif) -> webp 1200w + 640w
// - loghi clienti (.jpg) -> webp alla dimensione originale
// - logo EES e motivi grafici -> copiati (png) + webp
import sharp from 'sharp';
import { readdir, mkdir, copyFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const SRC = path.resolve(here, '../../assets/scraped');
const OUT = path.resolve(here, '../assets/img');
const WEBP_MIRROR = path.resolve(here, '../../assets/webp');

await Promise.all(['sectors', 'clients', 'brand'].map((d) => mkdir(path.join(OUT, d), { recursive: true })));
await mkdir(WEBP_MIRROR, { recursive: true });

for (const file of await readdir(SRC)) {
  const src = path.join(SRC, file);
  const base = file.replace(/\.[a-z]+$/i, '');
  const img = sharp(src);
  const meta = await img.metadata();
  // copia webp 1:1 in /assets/webp (richiesta: convertire gli avif in webp)
  await sharp(src).webp({ quality: 86 }).toFile(path.join(WEBP_MIRROR, `${base}.webp`));

  if (file.startsWith('settori-')) {
    const slug = base.replace(/^settori-/, '').replace(/-ees$/, '');
    for (const w of [500, 320]) {
      await sharp(src).resize({ width: Math.min(w, meta.width) }).webp({ quality: 78 })
        .toFile(path.join(OUT, 'sectors', `${slug}-${w}.webp`));
    }
  } else if (file.startsWith('logo')) {
    const slug = base.replace(/^logo-?/i, '').replace(/-1$/, '').toLowerCase();
    await sharp(src).webp({ quality: 90 }).toFile(path.join(OUT, 'clients', `${slug}.webp`));
  } else {
    await copyFile(src, path.join(OUT, 'brand', file));
    await sharp(src).webp({ quality: 92, alphaQuality: 100 }).toFile(path.join(OUT, 'brand', `${base}.webp`));
  }
  console.log('ok', file, `${meta.width}x${meta.height}`, meta.format);
}
