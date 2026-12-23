import { module, test } from 'qunit';
import { setupTest } from 'parish-boundaries-ember/tests/helpers';
import config from 'parish-boundaries-ember/config/environment';

module('Unit | Adapter | application', function (hooks) {
  setupTest(hooks);

  test('it requests locations from the configured API', function (assert) {
    const adapter = this.owner.lookup('adapter:application');

    assert.strictEqual(
      adapter.buildURL('location'),
      `${config.host}/locations`,
    );
  });
});
