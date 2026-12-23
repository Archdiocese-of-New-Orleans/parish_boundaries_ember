import { module, test } from 'qunit';
import { setupRenderingTest } from 'parish-boundaries-ember/tests/helpers';
import {
  fakeSuggestion,
  setupFakeGoogleMaps,
} from 'parish-boundaries-ember/tests/helpers/fake-google-maps';
import {
  blur,
  click,
  fillIn,
  render,
  settled,
  triggerEvent,
  triggerKeyEvent,
  waitFor,
  waitUntil,
} from '@ember/test-helpers';
import AddressSearch from 'parish-boundaries-ember/components/address-search';

const OPTION = '.suggestions li';

module('Integration | Component | address-search', function (hooks) {
  setupRenderingTest(hooks);
  setupFakeGoogleMaps(hooks);

  hooks.beforeEach(async function (assert) {
    this.onSearch = (text) => assert.step(`search ${text}`);
    this.onPick = ({ formattedAddress }) =>
      assert.step(`pick ${formattedAddress}`);
    this.google.suggestions = [
      fakeSuggestion('7887 Walmsley Ave', 'New Orleans, LA', {
        formattedAddress: '7887 Walmsley Ave, New Orleans, LA 70125, USA',
      }),
      fakeSuggestion('7887 Walmer St', 'Metairie, LA'),
    ];
    const { onSearch, onPick } = this;
    await render(
      <template>
        <AddressSearch @onSearch={{onSearch}} @onPick={{onPick}} />
      </template>,
    );
    this.type = async (text) => {
      await fillIn('#address', text);
      await waitFor(OPTION);
    };
  });

  test('it suggests addresses and picks the one clicked', async function (assert) {
    await this.type('7887 Walm');
    assert.dom(OPTION).exists({ count: 2 });
    assert.dom(OPTION).hasText('7887 Walmsley Ave New Orleans, LA');
    assert.dom('.suggestions').includesText('Google Maps');
    assert.dom('#address').hasAttribute('aria-expanded', 'true');

    await click(OPTION);
    assert.dom('#address').hasValue('7887 Walmsley Ave, New Orleans, LA');
    assert.dom(OPTION).doesNotExist();
    assert.dom('#address').hasAttribute('aria-expanded', 'false');
    assert.verifySteps(['pick 7887 Walmsley Ave, New Orleans, LA 70125, USA']);
  });

  test('it asks Google once per pause, not for every letter', async function (assert) {
    fillIn('#address', '788');
    fillIn('#address', '7887');
    await this.type('7887 Walm');

    const inputs = this.google.suggestionRequests.map(({ input }) => input);
    assert.deepEqual(inputs, ['7887 Walm']);
  });

  test('it uses one billing token until a place is picked', async function (assert) {
    await this.type('7887');
    await fillIn('#address', '7887 Walm');
    await waitUntil(() => this.google.suggestionRequests.length === 2);
    await settled();
    await click(OPTION);
    await this.type('100 Main');

    const [first, second, third] = this.google.suggestionRequests.map(
      ({ sessionToken }) => sessionToken,
    );
    assert.strictEqual(first, second);
    assert.notStrictEqual(second, third);
    assert.verifySteps(['pick 7887 Walmsley Ave, New Orleans, LA 70125, USA']);
  });

  test('it works from the keyboard', async function (assert) {
    await this.type('7887 Walm');
    await triggerKeyEvent('#address', 'keydown', 'ArrowUp');
    assert
      .dom('#address')
      .hasAttribute('aria-activedescendant', 'suggestion-1');
    await triggerKeyEvent('#address', 'keydown', 'ArrowDown');
    assert.dom('#suggestion-0').hasAttribute('aria-selected', 'true');
    await triggerEvent('.search', 'submit');
    assert.verifySteps(['pick 7887 Walmsley Ave, New Orleans, LA 70125, USA']);

    await this.type('7887 Walm');
    await triggerKeyEvent('#address', 'keydown', 'Escape');
    assert.dom(OPTION).doesNotExist();
    assert.dom('#address').hasValue('7887 Walm');
  });

  test('it searches the text when no suggestion is chosen', async function (assert) {
    await this.type('7887 Walm');
    await click('button');

    assert.dom(OPTION).doesNotExist();
    assert.verifySteps(['search 7887 Walm']);
  });

  test('it searches the text when the place cannot load', async function (assert) {
    await this.type('7887 Walm');
    await click('#suggestion-1');

    assert.verifySteps(['search 7887 Walmer St, Metairie, LA']);
  });

  test('it hides the suggestions when the visitor leaves the box', async function (assert) {
    await this.type('7887 Walm');
    await blur('#address');

    assert.dom(OPTION).doesNotExist();
  });

  test('searching still works when suggestions fail', async function (assert) {
    this.google.suggestions = new Error('not allowed');
    await fillIn('#address', '7887 Walm');
    await waitUntil(() => this.google.suggestionRequests.length === 1);
    await settled();
    assert.dom(OPTION).doesNotExist();

    await click('button');
    assert.verifySteps(['search 7887 Walm']);
  });
});
