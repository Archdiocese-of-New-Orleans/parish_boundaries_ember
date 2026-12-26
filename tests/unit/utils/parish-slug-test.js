import { module, test } from 'qunit';
import { findBySlug, slugFor } from 'parish-boundaries-ember/utils/parish-slug';

const shape = (name, more = {}) => ({ properties: { name, ...more } });

module('Unit | Utility | parish-slug', function () {
  test('slugFor uses the API’s, and stays unique without it', function (assert) {
    assert.strictEqual(
      slugFor(shape('St. Rita Parish', { slug: 'st-rita-parish-harahan' })),
      'st-rita-parish-harahan',
    );
    assert.strictEqual(
      slugFor(shape('St. Thérèse of the Child Jesus Parish')),
      'st-therese-of-the-child-jesus-parish',
    );
    assert.strictEqual(
      slugFor(shape('St. Rita Parish', { locationId: 247 })),
      '247-st-rita-parish',
      'before the API sends one',
    );
    assert.strictEqual(
      slugFor(shape('Sts. Peter & Paul Parish')),
      'sts-peter-paul-parish',
    );
  });

  test('findBySlug finds a parish by its link, old or new', function (assert) {
    const harahan = shape('St. Rita Parish', {
      slug: 'st-rita-parish-harahan',
      locationId: 247,
    });
    const newOrleans = shape('St. Rita Parish', {
      slug: 'st-rita-parish-new-orleans',
      locationId: 248,
    });
    const backup = shape('Holy Name Parish');
    const features = [harahan, newOrleans, backup];

    assert.strictEqual(
      findBySlug(features, 'st-rita-parish-new-orleans'),
      newOrleans,
    );
    assert.strictEqual(findBySlug(features, '247-st-rita-parish'), harahan);
    assert.strictEqual(findBySlug(features, 'holy-name-parish'), backup);
    assert.strictEqual(findBySlug(features, 'st-rita-parish'), undefined);
    assert.strictEqual(findBySlug(features, '999-st-rita-parish'), undefined);
  });
});
