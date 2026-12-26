import { module, test } from 'qunit';
import {
  boundariesIn,
  boundaryOf,
  formatMiles,
  milesBetween,
  nearestChurches,
} from 'parish-boundaries-ember/utils/nearby';

// A square parish one hundredth of a degree wide.
function square(name, west, south, locationId) {
  const [east, north] = [west + 0.01, south + 0.01];
  return {
    properties: { name, locationId },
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

module('Unit | Utility | nearby', function () {
  test('milesBetween measures north and east', function (assert) {
    const cathedral = { lat: 29.958, lng: -90.0637 };
    const north = milesBetween(cathedral, { lat: 30.958, lng: -90.0637 });
    const east = milesBetween(cathedral, { lat: 29.958, lng: -89.0637 });

    assert.strictEqual(Math.round(north), 69);
    assert.strictEqual(Math.round(east), 60);
  });

  test('formatMiles keeps a decimal for short trips', function (assert) {
    assert.strictEqual(formatMiles(0.44), '0.4 mi');
    assert.strictEqual(formatMiles(9.96), '10.0 mi');
    assert.strictEqual(formatMiles(15.4), '15 mi');
  });

  test('nearestChurches sorts by distance and leaves one out', function (assert) {
    const near = { name: 'Near', lat: 30.01, lng: -90 };
    const far = { name: 'Far', lat: 30.2, lng: -90 };
    const own = { name: 'Own', lat: 30, lng: -90 };
    const unplaced = { name: 'Unplaced', lat: null, lng: null };
    const churches = [far, unplaced, own, near];
    const position = { lat: 30, lng: -90 };

    assert.deepEqual(
      nearestChurches(churches, position, 2, own).map(
        ({ church }) => church.name,
      ),
      ['Near', 'Far'],
    );
    assert.strictEqual(nearestChurches(churches, position, 1)[0].church, own);
  });

  test('boundaryOf prefers the linked shape, then the one around the church', function (assert) {
    const linked = square('Linked', -90.5, 30, 7);
    const around = square('Around', -90, 30);
    const features = [around, linked];
    const church = { id: '7', lat: 30.005, lng: -89.995 };

    assert.strictEqual(boundaryOf(features, church), linked);
    assert.strictEqual(boundaryOf(features, { ...church, id: '8' }), around);
    assert.strictEqual(
      boundaryOf(features, { id: '8', lat: 31, lng: -91 }),
      undefined,
    );
  });

  test('boundariesIn finds every shape that reaches into a box', function (assert) {
    const names = (box) =>
      boundariesIn(features, box).map(({ properties }) => properties.name);
    const features = [
      square('West', -90.03, 30),
      square('Middle', -90.01, 30),
      square('Far', -89, 30),
    ];

    assert.deepEqual(
      names({ south: 30.002, west: -90.008, north: 30.004, east: -90.006 }),
      ['Middle'],
      'a box inside one shape',
    );
    assert.deepEqual(
      names({ south: 29.9, west: -90.1, north: 30.1, east: -89.9 }),
      ['Middle', 'West'],
      'a box around two shapes, nearest its middle first',
    );
    assert.deepEqual(
      names({ south: 29.99, west: -90.006, north: 30.02, east: -90.004 }),
      ['Middle'],
      'a thin box across a shape, with no corner of either inside the other',
    );
    assert.deepEqual(
      names({ south: 31, west: -90, north: 31.1, east: -89.9 }),
      [],
    );
  });
});
