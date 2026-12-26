'use strict';

module.exports = function (environment) {
  const ENV = {
    modulePrefix: 'parish-boundaries-ember',
    environment,
    rootURL: '/',
    host: 'http://localhost:3000',
    PARISH_BOUNDARIES_URL: 'http://localhost:4200',
    locationType: 'history',
    pageTitle: {
      replace: true,
    },
    EmberENV: {
      EXTEND_PROTOTYPES: false,
      FEATURES: {
        // Here you can enable experimental features on an ember canary build
        // e.g. EMBER_NATIVE_DECORATOR_SUPPORT: true
      },
    },

    APP: {
      // Here you can pass flags/options to your application instance
      // when it is created
    },
  };

  // The languages visitors are offered. Spanish (es) and Vietnamese (vi) are
  // written but wait for a reader from each community before they are added.
  ENV.LANGUAGES = (process.env.LANGUAGES || 'en').split(',');

  ENV.GOOGLE_MAP_ID = process.env.GOOGLE_MAP_ID;
  ENV.GOOGLE_MAPS_API_KEY = process.env.GOOGLE_MAPS_API_KEY;

  if (environment === 'development') {
    // ENV.APP.LOG_RESOLVER = true;
    // ENV.APP.LOG_ACTIVE_GENERATION = true;
    // ENV.APP.LOG_TRANSITIONS = true;
    // ENV.APP.LOG_TRANSITIONS_INTERNAL = true;
    // ENV.APP.LOG_VIEW_LOOKUPS = true;
  }

  if (environment === 'test') {
    // Testem prefers this...
    ENV.locationType = 'none';

    // keep test console output quieter
    ENV.APP.LOG_ACTIVE_GENERATION = false;
    ENV.APP.LOG_VIEW_LOOKUPS = false;

    ENV.APP.rootElement = '#ember-testing';
    ENV.APP.autoboot = false;
  }

  if (environment === 'production') {
    // here you can enable a production-specific feature
    ENV.host = process.env.HOST;
    ENV.PARISH_BOUNDARIES_URL = process.env.PARISH_BOUNDARIES_URL;
  }

  return ENV;
};
