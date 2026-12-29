// Renders the interface art: node tools/assets/ui/build.mjs [name ...]   (needs playwright; set NODE_PATH)
import { createRequire } from 'module';
import { execFileSync } from 'child_process';
import path from 'path';
import { fileURLToPath } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.resolve(here, '../../../assets/ui');
const only = process.argv.slice(2);
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 1700, height: 960 }, deviceScaleFactor: 2 });
page.on('pageerror', e => { console.error(e); process.exit(1); });
await page.goto('file://' + path.join(here, 'art.html'));
await page.evaluate(() => Promise.all([800, 900].map(w => document.fonts.load(w + ' 100px AlegreyaUI'))));
for (const name of await page.evaluate(() => Object.keys(ART))) {
	if (only.length && !only.includes(name)) continue;
	await page.evaluate(n => { document.getElementById('stage').innerHTML = ART[n]; }, name);
	await page.waitForTimeout(250); // the grain picture decodes after the drawing is placed
	await page.locator('#stage svg').screenshot({ path: path.join(out, name + '.png'), omitBackground: true, scale: name === 'menu_pip_mask' ? 'css' : 'device' });
}
await browser.close();
execFileSync('python3', [path.join(here, 'to_webp.py'), out], { stdio: 'inherit' });
if (!only.length || only.includes('menu_pip_mask')) execFileSync('python3', [path.join(here, 'pip_mask.py')], { stdio: 'inherit' });
