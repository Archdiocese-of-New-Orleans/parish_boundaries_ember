import ENV from '../config/environment';

// Copies from December 25, 2026, for when the API can't be reached. The shapes
// themselves are looked after in Parish Portal.
const BACKUPS = {
  parishes: '/parish_boundaries12232026.json',
  deaneries: '/deaneries.json',
};

const PATIENCE = 8000;

// The shapes of the parishes or the deaneries, as GeoJSON.
export default async function loadShapes(kind) {
  try {
    const signal = AbortSignal.timeout(PATIENCE);
    return await read(`${ENV.host}/boundaries/${kind}`, { signal });
  } catch {
    return read(BACKUPS[kind]);
  }
}

async function read(url, options) {
  const response = await fetch(url, options);
  if (!response.ok) throw new Error(`${url} answered ${response.status}`);
  const geoJson = await response.json();
  if (!geoJson.features?.length) throw new Error(`${url} has no shapes`);
  return geoJson;
}
