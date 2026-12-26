# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
npm run start          # Dev server at localhost:4200
npm run build          # Production build
npm run test           # Lint + QUnit tests (single run)
npm run test:ember -- --server  # Watch mode tests
npm run lint           # Check JS, CSS, GJS
npm run lint:fix       # Auto-fix lint issues
```

Run a single test file:

```bash
npx ember test --filter "unit:models/location"
```

## Architecture

This is a **single-page Ember app (Vite + Embroider)** — all UI logic lives in one component with no route hierarchy. Templates use **GJS** (Glimmer JS) format — `<template>` blocks are co-located inside the component class file.

**Data flow:** The `parish-boundaries` component fetches `Location` records from a JSON:API backend (`config.host/locations`) filtered by the current map viewport. It uses an `ember-concurrency` restartable task (`fetchLocations`) so panning/zooming restarts the fetch rather than queuing multiple requests.

**Google Maps integration** is loaded via `@googlemaps/js-api-loader` through the `google-maps` service (`app/services/google-maps.js`). The map is mounted imperatively using an `ember-modifier` (`mapModifier`) that calls `setupMap(element)` on the DOM node. Markers use `google.maps.marker.AdvancedMarkerElement` and are managed in a `markers = new Map()` keyed by location ID. Each pin is drawn by `pinFor` in `app/utils/pins.js`.

**Geolocation:** On load, the browser's geolocation API is called. If the user's position is within ~186 miles of New Orleans (circular geofence check), the map centers on them; otherwise it defaults to the New Orleans city center.

**Viewport radius search:** `calcDistance()` computes the visible map radius from the northeast/southwest bounds after every pan/zoom (debounced 1s via `bounds_changed`). This radius is passed to the backend query.

**Boundary overlays:** A `boundaries` toggle switches between two `google.maps.Data` layers loaded as GeoJSON from the API's `/boundaries/parishes` and `/boundaries/deaneries` by `app/utils/load-shapes.js`. The shapes live in `parish_data` and are looked after in Parish Portal; the two files in `public/` are only a backup for when the API can't be reached. `locationId` in a shape's properties is its parish. Every shape has the same quiet style, set in `styleLayer`. Clicking a feature opens a `google.maps.InfoWindow`. A `_markerClicked` flag prevents the data layer click from firing when a marker is clicked.

**Parish links:** a selected parish is in the web address as `/parish/<slug>`, such as `/parish/st-rita-parish-harahan` (`parish-link` service, `app/utils/parish-slug.js`), so it can be linked to and shared. The slug comes from the API with each shape, which adds the city to names that repeat. An address or a position never goes in the address. So that a shared link is titled with the parish's name, `npm run build` ends with `scripts/share-pages.mjs`, which reads the parishes from the API (`HOST`) and writes `dist/parish/<slug>.html` for each; nginx serves that copy for `/parish/<slug>` and the plain page when there is none. The map component sits in the application template, not a route, so it stays put while the address changes.

**Nearby churches:** `app/utils/nearby.js` finds the churches nearest a position and the parishes that reach into a ZIP code or city.

**Languages:** every piece of visible text is in `app/translations/en.js`, with Spanish and Vietnamese beside it, and is read with `t` from `app/utils/language.js`. A test checks that each language has every key. Only the languages in the `LANGUAGES` build variable (default `en`) are offered to visitors; adding `?lang=es` or `?lang=vi` to the address previews one that is not offered yet. The language is fixed when the page loads, because Google's map can't change it later, so the switch reloads the page.

## Environment Setup

Requires a `.env` file in the project root:

```
GOOGLE_MAPS_API_KEY=<key>
GOOGLE_MAP_ID=<id>
HOST=https://parish-boundaries.herokuapp.com
LANGUAGES=en          # add es and vi once each has been reviewed
```

For local development, the backend is expected at `localhost:3000`. `HOST` in `.env` sets the production API URL.

## Key Files

- `app/components/parish-boundaries.gjs` — All component logic and template (map init, geocoding, filtering, data fetch, GeoJSON layers)
- `app/components/address-search.gjs` — Address box with Google Places suggestions; falls back to plain search if they fail
- `app/services/google-maps.js` — Loads the Maps JS API via `@googlemaps/js-api-loader`; caches the load promise; finds a location’s Street View photo
- `app/utils/school-finder-ids.js` — Each school’s School Finder number. Websites come from the API
- `app/templates/application.gjs` — Root layout (header, footer, `{{outlet}}`)
- `app/models/location.js` — Location model with computed `icon`, `mapPinLetter`, and `iconImg`. `streetView` is the camera for its photo, or null for no photo; it’s edited in Parish Portal (the `parish_ember` repo, `/street-view`)
- `app/models/dean.js` — Each deanery’s dean and phone, from the API’s public `/deans`, matched to a shape by the numeral in its name. They’re edited in Parish Portal (Deaneries page)
- `app/adapters/application.js` — JSONAPIAdapter pointing to `config.host`
- `config/environment.js` — ENV setup including Google Maps API key and map ID
