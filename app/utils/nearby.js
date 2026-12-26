import { contains, findBoundary } from './parish-finder';

const MILES_PER_DEGREE = 69.05;

// Close enough for sorting churches and for "2.4 mi": the archdiocese is small.
export function milesBetween(a, b) {
  const east = (a.lng - b.lng) * Math.cos((a.lat * Math.PI) / 180);
  return Math.hypot(a.lat - b.lat, east) * MILES_PER_DEGREE;
}

export function formatMiles(miles, unit = 'mi') {
  return `${miles < 10 ? miles.toFixed(1) : Math.round(miles)} ${unit}`;
}

// The closest churches to a position, nearest first, each with its distance.
export function nearestChurches(churches, position, count, except) {
  return churches
    .filter((church) => church !== except && church.lat && church.lng)
    .map((church) => ({ church, miles: milesBetween(position, church) }))
    .sort((a, b) => a.miles - b.miles)
    .slice(0, count);
}

// The shape a church belongs to. Parish Portal says which it is; a church
// without one of its own (a mission, say) gets the shape it stands in.
export function boundaryOf(features, church) {
  return (
    features.find(
      ({ properties }) => String(properties.locationId) === church.id,
    ) ?? findBoundary(features, church)
  );
}

// The shapes that reach into a box (`south`, `west`, `north`, `east`), such as
// a ZIP code's, starting with those whose middle is nearest the box's.
export function boundariesIn(features, box) {
  const middle = {
    lat: (box.south + box.north) / 2,
    lng: (box.west + box.east) / 2,
  };
  return features
    .filter((feature) => reaches(feature, box))
    .map((feature) => ({
      feature,
      miles: milesBetween(middle, middleOf(feature)),
    }))
    .sort((a, b) => a.miles - b.miles)
    .map(({ feature }) => feature);
}

export function middleOf(feature) {
  const corners = outlines(feature).flat();
  const sum = corners.reduce(
    (total, [lng, lat]) => ({ lat: total.lat + lat, lng: total.lng + lng }),
    { lat: 0, lng: 0 },
  );
  return { lat: sum.lat / corners.length, lng: sum.lng / corners.length };
}

function outlines({ geometry }) {
  const polygons =
    geometry.type === 'MultiPolygon'
      ? geometry.coordinates
      : [geometry.coordinates];
  return polygons.map(([outline]) => outline);
}

function reaches(feature, box) {
  const { south, west, north, east } = box;
  const isInBox = ([lng, lat]) =>
    lat >= south && lat <= north && lng >= west && lng <= east;
  const boxCorners = [
    [west, south],
    [east, south],
    [east, north],
    [west, north],
  ];

  return (
    // The box is inside the shape, or over one of its corners.
    boxCorners.some(([lng, lat]) => contains(feature, { lat, lng })) ||
    outlines(feature).some(
      (outline) =>
        outline.some(isInBox) ||
        // Or a side of the shape cuts across the box.
        outline.some(
          (corner, index) =>
            index > 0 &&
            boxCorners.some((boxCorner, side) =>
              cross(
                outline[index - 1],
                corner,
                boxCorner,
                boxCorners[(side + 1) % 4],
              ),
            ),
        ),
    )
  );
}

// Whether the line from a to b crosses the line from c to d.
function cross(a, b, c, d) {
  const turn = ([px, py], [qx, qy], [rx, ry]) =>
    Math.sign((qx - px) * (ry - py) - (qy - py) * (rx - px));
  return turn(a, b, c) !== turn(a, b, d) && turn(c, d, a) !== turn(c, d, b);
}
