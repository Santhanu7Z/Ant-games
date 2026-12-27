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
const page = await browser.newPage({ viewport: { width: 1200, height: 760 }, deviceScaleFactor: 2 });
page.on('pageerror', e => { console.error(e); process.exit(1); });
await page.goto('file://' + path.join(here, 'art.html'));
for (const name of await page.evaluate(() => Object.keys(ART))) {
	if (only.length && !only.includes(name)) continue;
	await page.evaluate(n => { document.getElementById('stage').innerHTML = ART[n]; }, name);
	await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(250); // the grain picture decodes after the drawing is placed
	await page.locator('#stage > svg').screenshot({ path: path.join(out, name + '.png'), omitBackground: true });
}
await browser.close();
execFileSync('python3', [path.join(here, 'to_webp.py'), out], { stdio: 'inherit' });
