import { module, test } from 'qunit';
import { escapeHtml, safeUrl } from 'parish-boundaries-ember/utils/escape-html';

module('Unit | Utility | escape-html', function () {
  test('markup in a value comes out as text', function (assert) {
    assert.strictEqual(
      escapeHtml('<img src=x onerror="alert(1)">'),
      '&lt;img src=x onerror=&quot;alert(1)&quot;&gt;',
    );
    assert.strictEqual(
      escapeHtml("St. Mary's & St. Ann"),
      'St. Mary&#39;s &amp; St. Ann',
    );
    assert.strictEqual(escapeHtml(null), '');
    assert.strictEqual(escapeHtml(70115), '70115');
  });

  test('only web addresses are kept as links', function (assert) {
    assert.strictEqual(
      safeUrl('https://example.org/a?b=1&c=2'),
      'https://example.org/a?b=1&amp;c=2',
    );
    assert.strictEqual(safeUrl('javascript:alert(1)'), '');
    assert.strictEqual(
      safeUrl('https://example.org/"onmouseover="x'),
      'https://example.org/&quot;onmouseover=&quot;x',
    );
    assert.strictEqual(safeUrl(undefined), '');
  });
});
