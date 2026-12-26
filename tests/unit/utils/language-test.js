import { module, test } from 'qunit';
import en from 'parish-boundaries-ember/translations/en';
import es from 'parish-boundaries-ember/translations/es';
import vi from 'parish-boundaries-ember/translations/vi';
import {
  language,
  pick,
  t,
  translate,
  useLanguage,
} from 'parish-boundaries-ember/utils/language';

const blanks = (text) => (text.match(/\{\w+\}/g) ?? []).sort();

module('Unit | Utility | language', function (hooks) {
  hooks.afterEach(() => useLanguage('en'));

  for (const [code, words] of Object.entries({ es, vi })) {
    test(`${code} says everything English does, with the same blanks`, function (assert) {
      assert.deepEqual(Object.keys(words).sort(), Object.keys(en).sort());
      for (const key of Object.keys(en)) {
        assert.deepEqual(blanks(words[key] ?? ''), blanks(en[key]), key);
      }
    });
  }

  test('t fills in the blanks, in the language in use', function (assert) {
    assert.strictEqual(language(), 'en');
    assert.strictEqual(t('call', { phone: '555-0100' }), 'Call 555-0100');

    useLanguage('es');
    assert.strictEqual(t('call', { phone: '555-0100' }), 'Llamar al 555-0100');
    assert.strictEqual(translate('vi', 'search'), 'Tìm');
  });

  test('pick only offers a language that has been turned on', function (assert) {
    const wanted = ['vi-VN', 'es-MX', 'en-US'];

    assert.strictEqual(pick({ wanted, offered: ['en'] }), 'en');
    assert.strictEqual(pick({ wanted, offered: ['en', 'es'] }), 'es');
    assert.strictEqual(pick({ wanted, offered: ['en', 'es', 'vi'] }), 'vi');
    assert.strictEqual(pick({ wanted: [null, 'fr'], offered: ['en'] }), 'en');
  });

  test('pick lets a reviewer preview a language from the address', function (assert) {
    const wanted = ['en-US'];

    assert.strictEqual(pick({ preview: 'vi', wanted, offered: ['en'] }), 'vi');
    assert.strictEqual(pick({ preview: 'xx', wanted, offered: ['en'] }), 'en');
  });
});
