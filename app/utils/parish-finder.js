// The GeoJSON shape that contains a position, if any.
export function findBoundary(features, position) {
  return features.find((feature) => contains(feature, position));
}

// The church for a boundary. Names repeat across the archdiocese and are not
// written the same way in both sources, so a church has to match on name and
// be in the right place. Returns undefined rather than guess.
export function findChurch(feature, churches) {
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

function contains(feature, position) {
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
