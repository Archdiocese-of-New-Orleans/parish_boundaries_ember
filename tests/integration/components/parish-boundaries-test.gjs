import { module, test } from 'qunit';
import { setupRenderingTest } from 'parish-boundaries-ember/tests/helpers';
import {
  fakeFeature,
  setupFakeGoogleMaps,
} from 'parish-boundaries-ember/tests/helpers/fake-google-maps';
import {
  click,
  fillIn,
  render,
  triggerKeyEvent,
  waitUntil,
} from '@ember/test-helpers';
import ParishBoundaries from 'parish-boundaries-ember/components/parish-boundaries';

const LOCATIONS = [
  {
    id: '1',
    type: 'Parish',
    name: 'St. Rita',
    address: '7100 Jefferson Hwy',
    city: 'Harahan',
    state: 'LA',
    zip: 70123,
    lat: 29.95,
    lng: -90.2,
  },
  { id: '2', type: 'School', name: 'St. Rita School', lat: 29.96, lng: -90.21 },
  { id: '3', type: 'Office', name: 'Chancery', lat: 29.97, lng: -90.12 },
];

module('Integration | Component | parish-boundaries', function (hooks) {
  setupRenderingTest(hooks);
  setupFakeGoogleMaps(hooks);

  hooks.beforeEach(function () {
    this.queries = [];
    this.owner.lookup('service:store').query = async (type, params) => {
      this.queries.push({ type, params });
      return LOCATIONS;
    };

    this.renderMap = async () => {
      await render(<template><ParishBoundaries /></template>);
      await waitUntil(() => this.google.layers.length === 2);
      [this.map] = this.google.maps;
      [this.parishes, this.deaneries] = this.google.layers;
      [this.infoWindow] = this.google.infoWindows;
    };

    // The component waits a second after the map moves before it searches.
    this.moveMap = async () => {
      this.map.trigger('bounds_changed');
      await waitUntil(() => this.google.markers.length === LOCATIONS.length, {
        timeout: 3000,
      });
    };
  });

  test('it shows the parish boundaries first', async function (assert) {
    await this.renderMap();

    assert.dom('h1').hasText('Find your Parish');
    assert.dom('#parishes').isChecked();
    assert.dom('#schools').isNotChecked();
    assert.dom('#offices').isNotChecked();
    assert.strictEqual(this.parishes.map, this.map);
    assert.strictEqual(this.deaneries.map, null);
  });

  test('it toggles between parish boundaries and deaneries', async function (assert) {
    await this.renderMap();
    assert.dom('button.link').hasText('Toggle Deaneries');

    await click('button.link');
    assert.strictEqual(this.parishes.map, null);
    assert.strictEqual(this.deaneries.map, this.map);
    assert.dom('button.link').hasText('Toggle Parish Boundaries');

    await click('button.link');
    assert.strictEqual(this.parishes.map, this.map);
    assert.strictEqual(this.deaneries.map, null);
  });

  test('it styles each shape from its GeoJSON properties', async function (assert) {
    await this.renderMap();
    const feature = fakeFeature({
      fill: '#c2185b',
      'fill-opacity': 0.3,
      stroke: '#000000',
      'stroke-opacity': 1,
      'stroke-width': 1.2,
    });
    const expected = {
      fillColor: '#c2185b',
      fillOpacity: 0.3,
      strokeColor: '#000000',
      strokeOpacity: 1,
      strokeWeight: 1.2,
    };

    assert.deepEqual(this.parishes.style(feature), expected);
    assert.deepEqual(this.deaneries.style(feature), expected);
  });

  test('clicking a shape shows its details', async function (assert) {
    await this.renderMap();

    this.parishes.trigger('click', {
      feature: fakeFeature({ name: 'St. Rita Parish' }),
      latLng: 'parish position',
    });
    assert.strictEqual(
      this.infoWindow.content,
      '<strong>St. Rita Parish</strong>',
    );
    assert.strictEqual(this.infoWindow.position, 'parish position');
    assert.strictEqual(this.infoWindow.openedOn, this.map);

    this.deaneries.trigger('click', {
      feature: fakeFeature({
        name: 'Deanery I',
        description: { value: '<div>Dean</div>' },
      }),
    });
    assert.strictEqual(
      this.infoWindow.content,
      '<strong>Deanery I</strong><div>Dean</div>',
    );

    this.deaneries.trigger('click', {
      feature: fakeFeature({ name: 'Deanery II' }),
    });
    assert.strictEqual(this.infoWindow.content, '<strong>Deanery II</strong>');
  });

  test('it searches once after the map stops moving', async function (assert) {
    await this.renderMap();
    this.map.trigger('bounds_changed');
    this.map.trigger('bounds_changed');
    await this.moveMap();

    assert.strictEqual(this.queries.length, 1);
    const { type, params } = this.queries[0];
    assert.strictEqual(type, 'location');
    assert.deepEqual(params.types, ['parish']);
    assert.strictEqual(params.lat, 29.987571);
    assert.strictEqual(params.lng, -90.210292);
    // The distance in miles to a corner 0.1 degrees north and east.
    assert.closeTo(params.distance, 9.15, 0.1);
  });

  test('the checkboxes show and hide each type of marker', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [parish, school, office] = this.google.markers;
    assert.strictEqual(parish.map, this.map);
    assert.strictEqual(school.map, null);
    assert.strictEqual(office.map, null);

    await click('#schools');
    await click('#offices');
    assert.strictEqual(school.map, this.map);
    assert.strictEqual(office.map, this.map);
    assert.deepEqual(this.queries.at(-1).params.types, [
      'parish',
      'school',
      'office',
    ]);

    await click('#parishes');
    assert.strictEqual(parish.map, null);
    assert.strictEqual(
      this.google.markers.length,
      3,
      'locations already on the map are not added again',
    );
  });

  test('clicking a marker shows the location, not the shape under it', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [marker] = this.google.markers;

    marker.trigger('gmp-click');
    this.parishes.trigger('click', {
      feature: fakeFeature({ name: 'Shape underneath' }),
    });

    assert.true(this.infoWindow.content.includes('St. Rita'));
    assert.true(this.infoWindow.content.includes('7100 Jefferson Hwy'));
    assert.false(this.infoWindow.content.includes('Shape underneath'));
    assert.strictEqual(this.infoWindow.anchor, marker);
  });

  test('searching for an address moves the map there', async function (assert) {
    await this.renderMap();
    const position = { lat: 30.4, lng: -90.1 };
    this.google.geocodeResponse = {
      results: [{ geometry: { location: position } }],
      status: 'OK',
    };

    await fillIn('input.large', '7887 Walmsley Ave');
    await click('button.large');

    assert.deepEqual(this.google.geocodeRequests, [
      { address: '7887 Walmsley Ave, Louisiana' },
    ]);
    assert.strictEqual(this.map.center, position);
    assert.strictEqual(this.map.zoom, 14);
    assert.strictEqual(this.google.markers[0].position, position);
    assert.dom().doesNotIncludeText('Searching...');
  });

  test('pressing Enter searches for the address', async function (assert) {
    await this.renderMap();

    await fillIn('input.large', '7887 Walmsley Ave');
    await triggerKeyEvent('input.large', 'keydown', 'A');
    assert.strictEqual(this.google.geocodeRequests.length, 0);

    await triggerKeyEvent('input.large', 'keydown', 'Enter');
    assert.deepEqual(this.google.geocodeRequests, [
      { address: '7887 Walmsley Ave, Louisiana' },
    ]);
  });

  test('a failed address search shows the status', async function (assert) {
    await this.renderMap();

    await fillIn('input.large', 'nowhere');
    await click('button.large');

    assert.dom().includesText('ZERO_RESULTS');
    assert.strictEqual(this.google.markers.length, 0);
  });

  test('it centers on a visitor in the New Orleans area', async function (assert) {
    this.position = { latitude: 29.95, longitude: -90.07 };
    await this.renderMap();

    assert.deepEqual(this.map.center, { lat: 29.95, lng: -90.07 });
  });

  test('it ignores the position of a visitor far away', async function (assert) {
    this.position = { latitude: 40.71, longitude: -74.01 };
    await this.renderMap();

    assert.deepEqual(this.map.center, { lat: 29.987571, lng: -90.210292 });
  });

  test('the boundary files it loads are valid', async function (assert) {
    await this.renderMap();

    for (const { url } of [this.parishes, this.deaneries]) {
      const response = await fetch(url);
      assert.true(response.ok, `${url} exists`);
      const { type, features } = await response.json();
      assert.strictEqual(type, 'FeatureCollection');
      assert.true(features.length > 0, `${url} has shapes`);

      const problems = features.flatMap(findProblems);
      assert.deepEqual(problems, [], `${url} has no invalid shapes`);
    }
  });
});

function findProblems({ properties, geometry }, index) {
  const label = `${index}: ${properties.name}`;
  const problems = [];

  if (!properties.name?.trim()) problems.push(`${label} has no name`);
  for (const key of ['fill', 'fill-opacity', 'stroke', 'stroke-width']) {
    if (properties[key] === undefined) problems.push(`${label} has no ${key}`);
  }

  const polygons = {
    Polygon: [geometry.coordinates],
    MultiPolygon: geometry.coordinates,
  }[geometry.type];
  if (!polygons) return [...problems, `${label} is a ${geometry.type}`];

  for (const ring of polygons.flat()) {
    const [first, last] = [ring[0], ring.at(-1)];
    if (ring.length < 4 || first[0] !== last[0] || first[1] !== last[1]) {
      problems.push(`${label} is not a closed shape`);
    }
    // GeoJSON is longitude first; swapped coordinates would fail here.
    if (
      !ring.every(
        ([lng, lat]) => lng > -92 && lng < -88 && lat > 28 && lat < 32,
      )
    ) {
      problems.push(`${label} is outside southeast Louisiana`);
    }
  }
  return problems;
}
