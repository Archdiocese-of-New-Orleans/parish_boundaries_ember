import FINDER_IDS from './parish-finder-ids';
import SCHOOL_FINDER_IDS from './school-finder-ids';

const FINDER = 'https://nolacatholic.org/parishfinder';
const SCHOOL_FINDER = 'https://nolacatholic.org/schoolfinder';
const SEARCH = 'https://nolacatholic.org/search';

// Where to read more about a place. For a parish, its own panel on the Parish
// Finder, which opens for the number after the #. `church` may be missing when
// all that is known is the name on the boundary.
export function parishInfoUrl(name, church) {
  const isParish = !church || church.type === 'Parish';
  const finderId = isParish ? FINDER_IDS[church?.id] : null;
  if (finderId) return `${FINDER}#${finderId}`;

  // A parish not in the list yet gets the Finder's list, filtered by name.
  const page = isParish && finderId !== null ? FINDER : SEARCH;
  // The Finder wants every word to match, and its names often lack "Parish".
  const query = page === FINDER ? name.replace(/ Parish$/, '') : name;
  return `${page}?query=${encodeURIComponent(query)}`;
}

// A school's own panel on the School Finder, if it has one.
export function schoolFinderUrl({ id }) {
  const finderId = SCHOOL_FINDER_IDS[id];
  return finderId ? `${SCHOOL_FINDER}#${finderId}` : null;
}

// The best single page about a place, for its name to link to.
export function infoUrl(location) {
  const { id, type, name, website } = location;
  if (type === 'Parish') return parishInfoUrl(name, location);
  if (website) return website;
  if (type !== 'School') return parishInfoUrl(name, location);

  // A school not in the list yet gets the Finder's list, filtered by name.
  const page = SCHOOL_FINDER_IDS[id] === null ? SEARCH : SCHOOL_FINDER;
  return (
    schoolFinderUrl(location) ?? `${page}?query=${encodeURIComponent(name)}`
  );
}

// The GeoJSON shape that contains a position, if any.
export function findBoundary(features, position) {
  return features.find((feature) => contains(feature, position));
}

// The church for a boundary. Parish Portal says which it is, except in the backup
// copy of the shapes, or when it is closed. Then it goes by name. Names repeat across the archdiocese and are not
// written the same way in both sources, so a church has to match on name and
// be in the right place. Returns undefined rather than guess.
export function findChurch(feature, churches) {
  const { locationId } = feature.properties;
  const linked = churches.find(({ id }) => id === String(locationId));
  if (linked) return linked;

  const name = simplify(feature.properties.name);
  const isSame = (church) => simplify(church.name) === name;
  const matches = churches.filter((church) =>
    ` ${simplify(church.name)} `.includes(` ${name} `),
  );
  const inside = matches.filter((church) => contains(feature, church));

  return (
    inside.find(isSame) ??
    inside[0] ??
    matches.find((church) => isSame(church) && isBeside(feature, church))
  );
}

function simplify(name) {
  return name
    .toLowerCase()
    .replace(/['’]/g, '')
    .replace(/[^a-z]+/g, ' ')
    .replace(/\b(saint|sts)\b/g, 'st')
    .replace(/\b(the|parish|church|catholic)\b/g, ' ')
    .replace(/ +/g, ' ')
    .trim();
}

function polygons({ geometry }) {
  return geometry.type === 'MultiPolygon'
    ? geometry.coordinates
    : [geometry.coordinates];
}

export function contains(feature, position) {
  return polygons(feature).some(
    ([outline, ...holes]) =>
      isInRing(outline, position) &&
      !holes.some((hole) => isInRing(hole, position)),
  );
}

// Counts how many edges a line running east from the position crosses.
function isInRing(ring, { lat, lng }) {
  let inside = false;
  for (let i = 1; i < ring.length; i++) {
    const [lng1, lat1] = ring[i - 1];
    const [lng2, lat2] = ring[i];
    if (
      lat1 > lat !== lat2 > lat &&
      lng < ((lng2 - lng1) * (lat - lat1)) / (lat2 - lat1) + lng1
    ) {
      inside = !inside;
    }
  }
  return inside;
}

// Within about a mile of a corner: some churches sit just over their own line.
function isBeside(feature, { lat, lng }) {
  return polygons(feature)
    .flat(2)
    .some(
      ([cornerLng, cornerLat]) =>
        Math.hypot(cornerLat - lat, (cornerLng - lng) * 0.87) < 0.015,
    );
}
