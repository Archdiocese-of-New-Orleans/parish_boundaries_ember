'use strict';

module.exports = {
  extends: ['stylelint-config-standard'],
  rules: {
    // Keep `min-width`/`max-width`: older phones ignore the range syntax.
    'media-feature-range-notation': 'prefix',

    // iPhones still need the -webkit- prefix for this one.
    'property-no-vendor-prefix': [
      true,
      { ignoreProperties: ['text-size-adjust'] },
    ],

    // This stylesheet mirrors the nolacatholic.org theme, which uses camelCase
    // ids and classes and relies on the order of its repeated selectors.
    'selector-id-pattern': null,
    'selector-class-pattern': null,
    'no-duplicate-selectors': null,
    'no-descending-specificity': null,
  },
};
