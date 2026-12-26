import { module, test } from 'qunit';
import { findBySlug, slugFor } from 'parish-boundaries-ember/utils/parish-slug';

const shape = (name, locationId) => ({ properties: { name, locationId } });

module('Unit | Utility | parish-slug', function () {
  test('slugFor leads with the parish’s number when it has one', function (assert) {
    assert.strictEqual(
      slugFor(shape('St. Thérèse of the Child Jesus Parish', 12)),
      '12-st-therese-of-the-child-jesus-parish',
    );
    assert.strictEqual(
      slugFor(shape('Sts. Peter & Paul Parish')),
      'sts-peter-paul-parish',
    );
  });

  test('findBySlug goes by the number, then by the name', function (assert) {
    const harahan = shape('St. Rita Parish', 247);
    const newOrleans = shape('St. Rita Parish', 248);
    const unnumbered = shape('Holy Name Parish');
    const features = [harahan, newOrleans, unnumbered];

    assert.strictEqual(findBySlug(features, '248-st-rita-parish'), newOrleans);
    assert.strictEqual(findBySlug(features, '247-renamed'), harahan);
    assert.strictEqual(findBySlug(features, 'holy-name-parish'), unnumbered);
    assert.strictEqual(findBySlug(features, '999-st-rita-parish'), undefined);
  });
});
