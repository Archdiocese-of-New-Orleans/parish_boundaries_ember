import { module, test } from 'qunit';
import { setupTest } from 'parish-boundaries-ember/tests/helpers';
import config from 'parish-boundaries-ember/config/environment';

module('Unit | Model | location', function (hooks) {
  setupTest(hooks);

  for (const [type, letter] of [
    ['Parish', 'P'],
    ['School', 'S'],
    ['Office', 'O'],
  ]) {
    test(`a ${type} uses the ${letter} marker`, function (assert) {
      const store = this.owner.lookup('service:store');
      const location = store.createRecord('location', { type });
      const url = `${config.PARISH_BOUNDARIES_URL}/m/${letter}.png`;

      assert.strictEqual(location.mapPinLetter, letter);
      assert.strictEqual(location.icon, url);
      assert.strictEqual(location.iconImg.tagName, 'IMG');
      assert.strictEqual(location.iconImg.getAttribute('src'), url);
    });
  }
});
