import { module, test } from 'qunit';
import { setupTest } from 'parish-boundaries-ember/tests/helpers';

const FOUND = {
  status: 'OK',
  pano_id: 'pano',
  location: { lat: 29.9, lng: -90.1 },
};
const CHURCH = {
  lat: 29.95,
  lng: -90.2,
  address: 'Church: 835 Melody Drive',
  city: 'Metairie',
  state: 'LA',
  zip: 70002,
};
// Churches whose photo is found by address, by map pin and by camera spot.
const BY_ADDRESS = '191';
const BY_PIN = '182';
const BY_SPOT = '259';

module('Unit | Service | google-maps', function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    this.service = this.owner.lookup('service:google-maps');
    this.requests = [];
    this.answer = FOUND;
    this.originalFetch = window.fetch;
    window.fetch = async (url) => {
      this.requests.push(new URL(url));
      if (this.answer instanceof Error) throw this.answer;
      return { json: async () => this.answer };
    };
  });

  hooks.afterEach(function () {
    window.fetch = this.originalFetch;
  });

  test('it finds a photo by address, without the label', async function (assert) {
    const photo = await this.service.findPhoto({ ...CHURCH, id: BY_ADDRESS });

    assert.strictEqual(
      this.requests[0].searchParams.get('location'),
      '835 Melody Drive, Metairie, LA 70002',
    );
    const src = new URL(photo.src).searchParams;
    const link = new URL(photo.link).searchParams;
    assert.strictEqual(src.get('pano'), 'pano');
    assert.strictEqual(link.get('pano'), 'pano');
    assert.strictEqual(link.get('viewpoint'), '29.9,-90.1');
    assert.ok(src.get('heading'));
    assert.strictEqual(src.get('heading'), link.get('heading'));
    assert.notOk(link.has('key'));
  });

  test('it finds a photo by map pin', async function (assert) {
    await this.service.findPhoto({ ...CHURCH, id: BY_PIN });
    assert.strictEqual(
      this.requests[0].searchParams.get('location'),
      '29.95,-90.2',
    );
  });

  test('it finds a photo by camera spot and zooms in', async function (assert) {
    const photo = await this.service.findPhoto({ ...CHURCH, id: BY_SPOT });
    assert.strictEqual(
      this.requests[0].searchParams.get('location'),
      '30.04352,-90.26919',
    );
    assert.strictEqual(new URL(photo.src).searchParams.get('fov'), '40');
    assert.strictEqual(new URL(photo.link).searchParams.get('fov'), '40');
  });

  test('it only has photos of the churches that were checked', function (assert) {
    assert.true(this.service.hasPhoto({ id: BY_PIN }));
    assert.false(this.service.hasPhoto({ id: '1' }));
  });

  test('it has no photo when Google has none or can’t be reached', async function (assert) {
    this.answer = { status: 'ZERO_RESULTS' };
    assert.strictEqual(
      await this.service.findPhoto({ ...CHURCH, id: BY_PIN }),
      null,
    );
    this.answer = new Error('offline');
    assert.strictEqual(
      await this.service.findPhoto({ ...CHURCH, id: BY_PIN }),
      null,
    );
  });
});
