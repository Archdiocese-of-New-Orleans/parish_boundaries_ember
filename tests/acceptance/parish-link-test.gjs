import { module, test } from 'qunit';
import { click, currentURL, settled, visit } from '@ember/test-helpers';
import { setupApplicationTest } from 'parish-boundaries-ember/tests/helpers';
import { setupFakeGoogleMaps } from 'parish-boundaries-ember/tests/helpers/fake-google-maps';
import { setupFakeShapes } from 'parish-boundaries-ember/tests/helpers/fake-shapes';

const SHAPES = {
  type: 'FeatureCollection',
  features: [
    {
      type: 'Feature',
      properties: {
        name: 'St. Rita Parish',
        locationId: 248,
        slug: 'st-rita-parish-new-orleans',
      },
      geometry: {
        type: 'Polygon',
        coordinates: [
          [
            [-90.13, 29.95],
            [-90.11, 29.95],
            [-90.11, 29.97],
            [-90.13, 29.97],
            [-90.13, 29.95],
          ],
        ],
      },
    },
  ],
};

module('Acceptance | parish link', function (hooks) {
  setupApplicationTest(hooks);
  setupFakeGoogleMaps(hooks);
  setupFakeShapes(hooks);

  hooks.beforeEach(function () {
    this.shapes = { parishes: SHAPES, deaneries: SHAPES };
    this.owner.lookup('service:store').query = async () => [];
    this.cardShows = async () => {
      await settled();
      return document.querySelector('.parish-card h2')?.textContent ?? null;
    };
  });

  test('a parish has its own address, which opens it', async function (assert) {
    await visit('/parish/st-rita-parish-new-orleans');

    assert.strictEqual(await this.cardShows(), 'St. Rita Parish');
    assert.deepEqual(this.google.maps[0].fittedTo, {
      south: 29.95,
      west: -90.13,
      north: 29.97,
      east: -90.11,
    });

    await click('.parish-card .notice-close');
    assert.strictEqual(currentURL(), '/');
  });

  test('a link from when they led with a number still works', async function (assert) {
    await visit('/parish/248-an-older-name');

    assert.strictEqual(await this.cardShows(), 'St. Rita Parish');
  });

  test('clicking a parish puts it in the address', async function (assert) {
    await visit('/');
    assert.strictEqual(await this.cardShows(), null);

    const [parishes] = this.google.layers;
    parishes.trigger('click', { feature: { getId: () => 0 } });
    await settled();

    assert.strictEqual(currentURL(), '/parish/st-rita-parish-new-orleans');
    assert.strictEqual(await this.cardShows(), 'St. Rita Parish');
  });

  test('an address for no parish goes back to the plain map', async function (assert) {
    await visit('/parish/999-nowhere');

    assert.strictEqual(await this.cardShows(), null);
    assert.strictEqual(currentURL(), '/');
  });

  test('the logo leads back to the start of the app', async function (assert) {
    await visit('/');

    assert.dom('.site-home').hasAttribute('href', '/');
    assert.dom('.site-nav a').hasAttribute('href', 'https://nolacatholic.org');
  });
});
