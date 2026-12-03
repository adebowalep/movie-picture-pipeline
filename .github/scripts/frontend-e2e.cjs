// Usage: node frontend-e2e.cjs <frontend-url> <api-url> [screenshot-path]
// Loads the frontend in a real browser and proves it renders the movies served by the backend.
const { chromium } = require('playwright-core');

async function main() {
  const [frontendUrl, apiUrl, screenshot = 'frontend.png'] = process.argv.slice(2);
  if (!frontendUrl || !apiUrl) throw new Error('usage: frontend-e2e.cjs <frontend-url> <api-url> [screenshot]');
  // new URL() normalises the host the same way the browser does before we compare request URLs.
  const api = new URL(apiUrl).href.replace(/\/$/, '');

  const { movies } = await (await fetch(`${api}/movies`)).json();
  if (!Array.isArray(movies) || movies.length === 0) throw new Error('backend returned no movies');

  const browser = await chromium.launch({ channel: process.env.PW_CHANNEL || 'chrome' });
  try {
    const page = await browser.newPage();
    // The bundle must call the URL it was built with; any other host means a wrong build argument.
    const listResponse = page.waitForResponse((r) => r.url() === `${api}/movies`, { timeout: 60000 });
    await page.goto(frontendUrl, { waitUntil: 'domcontentloaded', timeout: 60000 });
    if (!(await listResponse).ok()) throw new Error('the browser request to /movies failed');

    for (const movie of movies) {
      await page.locator('li.movieItem', { hasText: movie.title }).waitFor({ timeout: 30000 });
      console.log(`rendered: ${movie.title}`);
    }

    // Second integration path: clicking a movie fetches its details.
    await page.locator('li.movieItem', { hasText: movies[0].title }).click();
    await page.getByRole('heading', { name: movies[0].title }).waitFor({ timeout: 30000 });
    console.log(`details loaded: ${movies[0].title}`);

    await page.screenshot({ path: screenshot, fullPage: true });
  } finally {
    await browser.close();
  }
}

main().catch((error) => {
  console.error(`::error::frontend integration test failed: ${error.message}`);
  process.exit(1);
});
