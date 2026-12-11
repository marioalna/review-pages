const fs = require("fs");
const path = require("path");

const [configPath, modulesDir] = process.argv.slice(2);
if (!configPath) {
  console.error("usage: node capture_run.cjs <capture-config.json> [dir that holds node_modules/playwright]");
  process.exit(2);
}
const roots = [modulesDir, process.cwd()].filter(Boolean).map(dir => path.resolve(dir));
let playwright;
try {
  playwright = require(require.resolve("playwright", { paths: roots }));
} catch (error) {
  console.error("playwright not found. Install it outside the app: npm install --prefix <work_dir> playwright && npx --prefix <work_dir> playwright install chromium");
  process.exit(2);
}

const config = JSON.parse(fs.readFileSync(configPath, "utf8"));
const source = fs.readFileSync(path.join(__dirname, "capture.js"), "utf8").replace("__CONFIG__", JSON.stringify(config));
const capture = eval(`(${source})`);

(async () => {
  const browser = await playwright.chromium.launch();
  const page = await (await browser.newContext()).newPage();
  for (const site of config.sites) fs.mkdirSync(path.join(config.out, site.key), { recursive: true });
  console.log(await capture(page));
  await browser.close();
})().catch(error => { console.error(error); process.exit(1); });
