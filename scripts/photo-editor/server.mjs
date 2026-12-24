// A page for adjusting the church photos by hand. It runs only on this computer
// and saves to app/utils/church-photos.js. Start it with "npm run photos".
import { createServer } from 'node:http';
import { readFile, rename, writeFile } from 'node:fs/promises';

const PORT = 4300;
const API = 'https://parish-data.herokuapp.com';
const ROOT = new URL('../../', import.meta.url);
const PHOTOS = new URL('app/utils/church-photos.js', ROOT);
const PAGE = new URL('index.html', import.meta.url);
const START = 'export default {\n';
const ENTRY = /^ {2}\/\/ (.*)\n {2}(\d+): (\{.*\}),$/gm;

const env = await readFile(new URL('.env', ROOT), 'utf8');
const key = env.match(/^GOOGLE_MAPS_API_KEY=["']?([^"'\s]+)/m)[1];

async function loadChurches() {
  const query = 'types[]=parish&lat=30.1&lng=-90.1&distance=150';
  const response = await fetch(`${API}/locations?${query}`);
  const { data } = await response.json();
  return data
    .map(({ id, attributes }) => ({ ...attributes, id: Number(id) }))
    .filter(({ type }) => type === 'Parish')
    .sort((a, b) => a.name.localeCompare(b.name));
}

const churches = await loadChurches();

// The file as its opening comment and a map of ID to name and settings.
async function readPhotos() {
  const source = await readFile(PHOTOS, 'utf8');
  const header = source.slice(0, source.indexOf(START));
  const entries = new Map(
    [...source.matchAll(ENTRY)].map(([, name, id, settings]) => [
      Number(id),
      { name, settings },
    ]),
  );
  // Never rewrite a file this can't fully read.
  if (entries.size !== source.match(/^ {2}\d+:/gm).length) {
    throw new Error('church-photos.js has an entry in an unexpected form');
  }
  return { header, entries };
}

function format({ from, heading, fov, pitch }) {
  const place = Array.isArray(from) ? `[${from.join(', ')}]` : `'${from}'`;
  const parts = [`from: ${place}`, `heading: ${heading}`];
  if (fov !== 90) parts.push(`fov: ${fov}`);
  if (pitch !== 8) parts.push(`pitch: ${pitch}`);
  return `{ ${parts.join(', ')} }`;
}

function isValid({ from, heading, fov, pitch }) {
  const between = (value, low, high) =>
    Number.isFinite(value) && value >= low && value <= high;
  const place = Array.isArray(from)
    ? from.length === 2 && from.every(Number.isFinite)
    : from === 'pin' || from === 'address';
  return (
    place &&
    between(heading, 0, 360) &&
    between(fov, 10, 120) &&
    between(pitch, -90, 90)
  );
}

// Saves a church's settings, or removes its photo when there are none.
async function save({ id, photo }) {
  const church = churches.find((c) => c.id === id);
  if (!church || (photo && !isValid(photo))) throw new Error('bad request');

  const { header, entries } = await readPhotos();
  if (photo) {
    const name = entries.get(id)?.name ?? church.name.replace(/\s+/g, ' ');
    entries.set(id, { name, settings: format(photo) });
  } else {
    entries.delete(id);
  }

  const body = [...entries]
    .sort(([a], [b]) => a - b)
    .map(([key, { name, settings }]) => `  // ${name}\n  ${key}: ${settings},`)
    .join('\n');
  const draft = new URL('church-photos.js.tmp', PHOTOS);
  await writeFile(draft, `${header}${START}${body}\n};\n`);
  await rename(draft, PHOTOS);
}

async function photos() {
  const { default: current } = await import(
    `data:text/javascript,${encodeURIComponent(await readFile(PHOTOS, 'utf8'))}`
  );
  return current;
}

createServer(async (request, response) => {
  const reply = (status, type, body) => {
    response.writeHead(status, { 'content-type': type });
    response.end(body);
  };
  const json = (body) => reply(200, 'application/json', JSON.stringify(body));
  // Other websites open in the browser must not be able to read or save.
  const hosts = [`localhost:${PORT}`, `127.0.0.1:${PORT}`];
  if (!hosts.includes(request.headers.host))
    return reply(403, 'text/plain', '');

  try {
    if (request.method === 'GET' && request.url === '/') {
      return reply(200, 'text/html; charset=utf-8', await readFile(PAGE));
    }
    if (request.method === 'GET' && request.url === '/data') {
      return json({ key, churches, photos: await photos() });
    }
    if (request.method === 'POST' && request.url === '/save') {
      if (request.headers.origin !== `http://${request.headers.host}`) {
        return reply(403, 'text/plain', '');
      }
      let body = '';
      for await (const chunk of request) body += chunk;
      await save(JSON.parse(body));
      return json({ saved: true });
    }
    reply(404, 'text/plain', 'Not found');
  } catch (error) {
    reply(500, 'text/plain', error.message);
  }
}).listen(PORT, '127.0.0.1', () => {
  console.log(`${churches.length} churches. Open http://localhost:${PORT}`);
});
