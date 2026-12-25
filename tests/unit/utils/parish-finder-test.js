import { module, test } from 'qunit';
import SCHOOL_FINDER_IDS from 'parish-boundaries-ember/utils/school-finder-ids';
import {
  findBoundary,
  findChurch,
  infoUrl,
  parishInfoUrl,
  schoolFinderUrl,
} from 'parish-boundaries-ember/utils/parish-finder';

function square(name, west, south, size = 1) {
  const [east, north] = [west + size, south + size];
  return {
    properties: { name },
    geometry: {
      type: 'Polygon',
      coordinates: [
        [
          [west, south],
          [east, south],
          [east, north],
          [west, north],
          [west, south],
        ],
      ],
    },
  };
}

module('Unit | Utility | parish-finder', function () {
  test('it finds the boundary around a position', function (assert) {
    const west = square('West', -91, 30);
    const east = square('East', -90, 30);

    assert.strictEqual(
      findBoundary([west, east], { lat: 30.5, lng: -89.5 }),
      east,
    );
    assert.strictEqual(
      findBoundary([west, east], { lat: 29.5, lng: -89.5 }),
      undefined,
    );
  });

  test('it handles separate areas and holes', function (assert) {
    const [outer] = square('', -91, 30).geometry.coordinates;
    const [hole] = square('', -90.6, 30.4, 0.2).geometry.coordinates;
    const [island] = square('', -89, 30).geometry.coordinates;
    const feature = {
      properties: { name: 'Islands' },
      geometry: {
        type: 'MultiPolygon',
        coordinates: [[outer, hole], [island]],
      },
    };
    const has = (lat, lng) => Boolean(findBoundary([feature], { lat, lng }));

    assert.true(has(30.1, -90.9));
    assert.true(has(30.5, -88.5));
    assert.false(has(30.5, -90.5), 'inside the hole');
  });

  test('it tells apart churches with the same name', function (assert) {
    const kenner = { name: 'St. Rita - Kenner', lat: 30.5, lng: -90.5 };
    const slidell = { name: 'St. Rita - Slidell', lat: 30.5, lng: -89.5 };

    assert.strictEqual(
      findChurch(square('St. Rita Parish', -90, 30), [kenner, slidell]),
      slidell,
    );
  });

  test('it uses the parish the shape is linked to', function (assert) {
    const near = { id: '1', name: 'St. Rita', lat: 30.5, lng: -90.5 };
    const linked = { id: '2', name: 'Something Else', lat: 32, lng: -92 };
    const feature = square('St. Rita Parish', -91, 30);

    feature.properties.locationId = 2;
    assert.strictEqual(findChurch(feature, [near, linked]), linked);
    assert.strictEqual(findChurch(feature, [near]), near, 'by name if closed');

    feature.properties.locationId = null;
    assert.strictEqual(findChurch(feature, [near, linked]), near);
  });

  test('it matches names that are written differently', function (assert) {
    for (const [boundary, church] of [
      ['St. Peter and Paul Parish', 'Sts. Peter And Paul'],
      ['Holy Rosary Parish', 'Our Lady of The Holy Rosary'],
      ['Mary, Queen of Vietnam Parish', 'Mary Queen of Vietnam'],
    ]) {
      const record = { name: church, lat: 30.5, lng: -90.5 };
      assert.strictEqual(
        findChurch(square(boundary, -91, 30), [record]),
        record,
        church,
      );
    }
  });

  test('it prefers the exact name', function (assert) {
    const claver = { name: 'St. Peter Claver', lat: 30.5, lng: -90.5 };
    const peter = { name: 'St. Peter', lat: 30.6, lng: -90.5 };

    assert.strictEqual(
      findChurch(square('St. Peter Parish', -91, 30), [claver, peter]),
      peter,
    );
  });

  test('it does not guess', function (assert) {
    const feature = square('St. Jude Parish', -91, 30);
    const other = { name: 'St. Rita', lat: 30.5, lng: -90.5 };
    const far = { name: 'St. Jude', lat: 32, lng: -90.5 };
    const beside = { name: 'St. Jude', lat: 29.995, lng: -91 };

    assert.strictEqual(findChurch(feature, [other, far]), undefined);
    assert.strictEqual(findChurch(feature, [far, beside]), beside);
  });

  test('parishInfoUrl opens a listed parish on the Parish Finder', function (assert) {
    assert.strictEqual(
      parishInfoUrl('Annunciation', { id: '150', type: 'Parish' }),
      'https://nolacatholic.org/parishfinder#20059',
    );
  });

  test('parishInfoUrl filters the Parish Finder for a parish with no number', function (assert) {
    const url = 'https://nolacatholic.org/parishfinder?query=St.%20Jude';

    assert.strictEqual(
      parishInfoUrl('St. Jude', { id: '999999', type: 'Parish' }),
      url,
    );
    assert.strictEqual(parishInfoUrl('St. Jude Parish'), url);
  });

  test('parishInfoUrl searches the site for anything the Parish Finder lacks', function (assert) {
    const search = 'https://nolacatholic.org/search?query=';

    assert.strictEqual(
      parishInfoUrl('Chancery', { id: '150', type: 'Office' }),
      `${search}Chancery`,
    );
    assert.strictEqual(
      parishInfoUrl('St. Michael', { id: '287', type: 'Parish' }),
      `${search}St.%20Michael`,
    );
  });

  test('schoolFinderUrl opens the school’s panel', function (assert) {
    assert.strictEqual(
      schoolFinderUrl({ id: '108' }),
      'https://nolacatholic.org/schoolfinder#18925',
    );
    assert.strictEqual(schoolFinderUrl({ id: '141' }), null);
    assert.strictEqual(schoolFinderUrl({ id: '999999' }), null);
  });

  test('infoUrl prefers a school’s own website, then its panel', function (assert) {
    const url = (id, website) =>
      infoUrl({ id, name: 'St. Rita', type: 'School', website });

    assert.strictEqual(
      url('108', 'https://www.example.org'),
      'https://www.example.org',
    );
    assert.strictEqual(
      url('108'),
      'https://nolacatholic.org/schoolfinder#18925',
    );
    assert.strictEqual(
      url('141'),
      'https://nolacatholic.org/search?query=St.%20Rita',
      'has neither',
    );
    assert.strictEqual(
      url('999999'),
      'https://nolacatholic.org/schoolfinder?query=St.%20Rita',
      'not in the list yet',
    );
  });

  test('infoUrl uses an office’s website, but a parish’s panel', function (assert) {
    const website = 'https://www.example.org';
    const office = { id: '1', type: 'Office', name: 'Chancery' };
    const parish = { id: '150', type: 'Parish', name: 'Annunciation' };

    assert.strictEqual(infoUrl({ ...office, website }), website);
    assert.strictEqual(
      infoUrl(office),
      'https://nolacatholic.org/search?query=Chancery',
    );
    assert.strictEqual(
      infoUrl({ ...parish, website }),
      'https://nolacatholic.org/parishfinder#20059',
    );
  });

  test('no School Finder panel is used twice', function (assert) {
    const ids = Object.values(SCHOOL_FINDER_IDS).filter(Boolean);

    assert.strictEqual(new Set(ids).size, ids.length);
    assert.true(ids.every(Number.isInteger));
  });
});
