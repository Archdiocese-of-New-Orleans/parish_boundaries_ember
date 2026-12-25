import { module, test } from 'qunit';
import { setupTest } from 'parish-boundaries-ember/tests/helpers';
import config from 'parish-boundaries-ember/config/environment';

module('Unit | Model | dean', function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    this.originalFetch = window.fetch;
  });

  hooks.afterEach(function () {
    window.fetch = this.originalFetch;
  });

  // Goes through the real store, which the map's own tests replace.
  test('it reads the deans the API sends', async function (assert) {
    const urls = [];
    window.fetch = async (request) => {
      urls.push(request.url ?? request);
      const attributes = {
        numeral: 'IV',
        'dean-name': 'Rev. A. Dean, V.F.',
        'dean-phone': '(504) 555-0100',
      };
      return new Response(
        JSON.stringify({ data: [{ id: '4', type: 'deans', attributes }] }),
        { headers: { 'Content-Type': 'application/vnd.api+json' } },
      );
    };

    const store = this.owner.lookup('service:store');
    const [dean] = Array.from(await store.query('dean', {}));

    assert.deepEqual(urls, [`${config.host}/deans`]);
    assert.strictEqual(dean.numeral, 'IV');
    assert.strictEqual(dean.deanName, 'Rev. A. Dean, V.F.');
    assert.strictEqual(dean.deanPhone, '(504) 555-0100');
  });
});
