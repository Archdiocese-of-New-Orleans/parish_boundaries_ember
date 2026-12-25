import { module, test } from 'qunit';
import { setupTest } from 'parish-boundaries-ember/tests/helpers';

module('Unit | Serializer | location', function (hooks) {
  setupTest(hooks);

  // Replace this with your real tests.
  test('it exists', function (assert) {
    let store = this.owner.lookup('service:store');
    let serializer = store.serializerFor('location');

    assert.ok(serializer);
  });

  test('it serializes records', function (assert) {
    let store = this.owner.lookup('service:store');
    let record = store.createRecord('location', {});

    let serializedRecord = record.serialize();

    assert.ok(serializedRecord);
  });

  test('it reads the Street View camera from the API', async function (assert) {
    const camera = {
      lat: 29.9,
      lng: -90.1,
      heading: 257,
      fov: 90,
      pitch: 8,
    };
    const attributes = [{ 'street-view': camera }, { 'street-view': null }, {}];
    const { fetch } = window;
    window.fetch = async () =>
      new Response(
        JSON.stringify({
          data: attributes.map((attributes, index) => ({
            type: 'locations',
            id: String(index + 1),
            attributes: { type: 'School', ...attributes },
          })),
        }),
        { headers: { 'Content-Type': 'application/vnd.api+json' } },
      );
    try {
      const store = this.owner.lookup('service:store');
      const records = await store.query('location', { types: ['school'] });
      const [withCamera, without, oldApi] = records.map(
        ({ streetView }) => streetView,
      );

      assert.deepEqual(withCamera, camera);
      assert.strictEqual(without, null);
      assert.strictEqual(oldApi, undefined, 'before the API sends it');

      const { hasPhoto } = this.owner.lookup('service:google-maps');
      assert.deepEqual(records.map(hasPhoto), [true, false, false]);
    } finally {
      window.fetch = fetch;
    }
  });
});
