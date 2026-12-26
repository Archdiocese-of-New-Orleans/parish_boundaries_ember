// Writes a copy of the built page for each parish, at dist/parish/<slug>.html,
// with the parish's name in its title. Messages, Facebook and the like read
// only the page's head, never the app, so without these every shared parish
// link would be titled "Find Your Catholic Parish". nginx serves a copy when
// one matches the address and the plain page when none does.
//
// The parishes come from the API as this is built. A parish added or renamed
// afterwards gets the plain title until the next deploy, and if the API can't
// be reached no copies are written. Neither breaks a link.
import { mkdir, readFile, writeFile } from 'node:fs/promises';

const SITE = 'https://parishboundaries.nolacatholic.org';
const PATIENCE = 20000;

export function pageFor(page, { name, slug }) {
  const title = escape(name);
  const about = escape(
    `See the area ${name} serves in the Archdiocese of New Orleans, with directions to the church and a link to its Mass times.`,
  );
  const url = `${SITE}/parish/${slug}`;
  return page
    .replace(
      /<title>.*?<\/title>/,
      () => `<title>${title} | Archdiocese of New Orleans</title>`,
    )
    .replace(
      /(<meta name="description" content=")[^"]*/,
      (_, start) => start + about,
    )
    .replace(
      /(<meta property="og:title" content=")[^"]*/,
      (_, start) => start + title,
    )
    .replace(
      /(<meta property="og:description" content=")[^"]*/,
      (_, start) => start + about,
    )
    .replace(
      /(\s*)(<meta property="og:image" )/,
      (_, space, image) =>
        `${space}<meta property="og:url" content="${url}">${space}${image}`,
    );
}

function escape(text) {
  return text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

async function parishes(host) {
  const response = await fetch(`${host}/boundaries/parishes`, {
    signal: AbortSignal.timeout(PATIENCE),
  });
  if (!response.ok) throw new Error(`the API answered ${response.status}`);
  const { features } = await response.json();
  return features
    .map(({ properties }) => properties)
    .filter(({ name, slug }) => name && /^[a-z0-9-]+$/.test(slug ?? ''));
}

async function main() {
  const host = process.env.HOST;
  if (!host) {
    console.log('share pages: HOST is not set, so none were written');
    return;
  }

  let list;
  try {
    list = await parishes(host);
  } catch (error) {
    console.warn(`share pages: none were written (${error.message})`);
    return;
  }

  const page = await readFile('dist/index.html', 'utf8');
  await mkdir('dist/parish', { recursive: true });
  await Promise.all(
    list.map((parish) =>
      writeFile(`dist/parish/${parish.slug}.html`, pageFor(page, parish)),
    ),
  );
  console.log(`share pages: wrote ${list.length}`);
}

if (import.meta.url === `file://${process.argv[1]}`) await main();
