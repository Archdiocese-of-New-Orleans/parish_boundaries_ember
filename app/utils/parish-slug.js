// The part of a parish's web address after /parish/, such as
// "st-rita-parish-harahan". The API works it out, adding the city to the names
// that repeat across the archdiocese. Until the API sends one, the parish's
// number leads instead ("247-st-rita-parish"), so that two parishes with one
// name never share a link. The backup copy of the shapes has neither.
export function slugFor({ properties }) {
  const { slug, locationId, name } = properties;
  if (slug) return slug;
  return locationId ? `${locationId}-${nameSlug(name)}` : nameSlug(name);
}

function nameSlug(name) {
  return name
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
}

// Also finds a parish by the number that led the first links, as in
// "248-st-rita-parish", so that one already copied still works.
export function findBySlug(features, slug) {
  const id = slug.match(/^(\d+)-/)?.[1];
  return (
    features.find((feature) => slugFor(feature) === slug) ??
    (id &&
      features.find(({ properties }) => String(properties.locationId) === id))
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
