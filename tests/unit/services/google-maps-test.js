import { module, test } from 'qunit';
import { setupTest } from 'parish-boundaries-ember/tests/helpers';

const FOUND = {
  status: 'OK',
  pano_id: 'pano',
  location: { lat: 29.9, lng: -90.1 },
};
const SCHOOL = {
  type: 'School',
  streetView: { lat: 30.04352, lng: -90.26919, heading: 0, fov: 40, pitch: -5 },
};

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

  test('it finds the photo at the camera spot and aims it', async function (assert) {
    const photo = await this.service.findPhoto(SCHOOL);

    const lookup = this.requests[0].searchParams;
    assert.strictEqual(lookup.get('location'), '30.04352,-90.26919');
    assert.strictEqual(lookup.get('radius'), '50');
    assert.strictEqual(lookup.get('source'), 'outdoor');

    const src = new URL(photo.src).searchParams;
    const link = new URL(photo.link).searchParams;
    for (const params of [src, link]) {
      assert.strictEqual(params.get('pano'), 'pano');
      assert.strictEqual(params.get('heading'), '0');
      assert.strictEqual(params.get('fov'), '40');
      assert.strictEqual(params.get('pitch'), '-5');
    }
    assert.strictEqual(link.get('viewpoint'), '29.9,-90.1');
    assert.notOk(link.has('key'));
  });

  test('it has a photo of any type of location with a camera', function (assert) {
    assert.true(this.service.hasPhoto(SCHOOL));
    assert.true(this.service.hasPhoto({ ...SCHOOL, type: 'Parish' }));
    assert.false(this.service.hasPhoto({ type: 'Parish', streetView: null }));
    assert.false(this.service.hasPhoto({ type: 'Parish' }));
  });

  test('it has no photo when Google has none or can’t be reached', async function (assert) {
    this.answer = { status: 'ZERO_RESULTS' };
    assert.strictEqual(await this.service.findPhoto(SCHOOL), null);
    this.answer = new Error('offline');
    assert.strictEqual(await this.service.findPhoto(SCHOOL), null);
  });
});
