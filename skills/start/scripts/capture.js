async (page) => {
  const CONFIG = __CONFIG__;
  const report = [];
  await page.setViewportSize({ width: CONFIG.width || 1440, height: CONFIG.height || 900 });
  for (const site of CONFIG.sites) {
    await page.goto(site.base + site.pages[0].path, { waitUntil: "networkidle" });
    const landed = new URL(page.url()).pathname;
    if (site.password && landed !== site.pages[0].path.split("?")[0] && await page.locator("input[type=password]").count()) {
      await page.evaluate(({ email, password, user }) => {
        const secret = document.querySelector("input[type=password]");
        const field = secret.form.querySelector(user || "input[type=email], input[name*=email], input[name*=user], input[name*=login], input[type=text]");
        if (field) field.value = email;
        secret.value = password;
        secret.form.requestSubmit();
      }, { email: site.email, password: site.password, user: (site.login_selectors || {}).user });
      await page.waitForTimeout(1500);
      await page.waitForLoadState("networkidle");
    }
    let saved = 0;
    const skipped = [];
    for (const entry of site.pages) {
      let status = 0;
      try {
        const response = await page.goto(site.base + entry.path, { waitUntil: "networkidle", timeout: 30000 });
        status = response ? response.status() : 0;
      } catch (error) { status = -1; }
      const reached = new URL(page.url()).pathname;
      if (status !== 200 || reached !== entry.path.split("?")[0]) { skipped.push(`${entry.key} (${status} ${reached})`); continue; }
      const name = entry.key.replace(/[^a-z0-9]+/gi, "_");
      await page.screenshot({ path: `${CONFIG.out}/${site.key}/${name}.jpg`, type: "jpeg", quality: 80, fullPage: CONFIG.fullPage !== false });
      saved += 1;
    }
    report.push(`${site.key}: ${saved} saved, ${skipped.length} skipped${skipped.length ? ": " + skipped.slice(0, 12).join(", ") : ""}`);
  }
  return report.join("\n");
}
