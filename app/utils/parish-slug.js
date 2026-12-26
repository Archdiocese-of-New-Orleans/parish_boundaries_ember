// The part of a parish's web address after /parish/, such as
// "252-st-thomas-parish". Names repeat across the archdiocese, so the parish's
// number in Parish Portal comes first whenever the shape has one.
export function slugFor({ properties }) {
  const name = properties.name
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
  return properties.locationId ? `${properties.locationId}-${name}` : name;
}

// Goes by the number, so a link still works after a parish is renamed.
export function findBySlug(features, slug) {
  const id = slug.match(/^(\d+)-/)?.[1];
  return (
    (id &&
      features.find(
        ({ properties }) => String(properties.locationId) === id,
      )) ||
    features.find((feature) => slugFor(feature) === slug)
  );
}

// The box around a shape, for fitting it on the map.
export function boxAround({ geometry }) {
  const polygons =
    geometry.type === 'MultiPolygon'
      ? geometry.coordinates
      : [geometry.coordinates];
  const corners = polygons.flatMap(([outline]) => outline);
  const lngs = corners.map(([lng]) => lng);
  const lats = corners.map(([, lat]) => lat);
  return {
    south: Math.min(...lats),
    west: Math.min(...lngs),
    north: Math.max(...lats),
    east: Math.max(...lngs),
  };
}
