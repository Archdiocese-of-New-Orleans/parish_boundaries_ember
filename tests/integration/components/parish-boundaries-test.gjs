import { module, test } from 'qunit';
import { setupRenderingTest } from 'parish-boundaries-ember/tests/helpers';
import {
  fakeFeature,
  fakeGroup,
  latLng,
  setupFakeGoogleMaps,
} from 'parish-boundaries-ember/tests/helpers/fake-google-maps';
import { setupFakeShapes } from 'parish-boundaries-ember/tests/helpers/fake-shapes';
import {
  blur,
  click,
  fillIn,
  focus,
  render,
  settled,
  triggerEvent,
  waitUntil,
} from '@ember/test-helpers';
import ParishBoundaries from 'parish-boundaries-ember/components/parish-boundaries';

const LOCATIONS = [
  {
    id: '1',
    type: 'Parish',
    name: 'St. Rita - Harahan',
    address: '7100 Jefferson Hwy',
    city: 'Harahan',
    state: 'LA',
    zip: 70123,
    lat: 29.95,
    lng: -90.2,
  },
  {
    id: '122',
    type: 'School',
    name: 'St. Rita School',
    website: 'https://school.example.org',
    lat: 29.96,
    lng: -90.21,
  },
  { id: '3', type: 'Office', name: 'Chancery', lat: 29.97, lng: -90.12 },
];

// The office still has no camera.
const WITH_CAMERAS = LOCATIONS.map((location) =>
  location.type === 'Office'
    ? { ...location, streetView: null }
    : {
        ...location,
        streetView: { lat: 29.9, lng: -90.1, heading: 257, fov: 90, pitch: 8 },
      },
);

const PIXEL =
  'data:image/gif;base64,R0lGODlhAQABAAAAACH5BAEKAAEALAAAAAABAAEAAAICTAEAOw==';

module('Integration | Component | parish-boundaries', function (hooks) {
  setupRenderingTest(hooks);
  setupFakeGoogleMaps(hooks);
  setupFakeShapes(hooks);

  hooks.beforeEach(function () {
    this.queries = [];
    // Stands in for the web address, which belongs to the test page here.
    this.link = {
      slug: null,
      shown: [],
      show(slug) {
        this.slug = slug;
        this.shown.push(slug);
      },
      onChange(callback) {
        this.changeTo = (slug) => {
          this.slug = slug;
          callback(slug);
        };
        return () => {};
      },
      urlFor: (slug) => `https://map.example/parish/${slug}`,
    };
    this.owner.register('service:parish-link', this.link, {
      instantiate: false,
    });
    this.locations = LOCATIONS;
    this.deans = [
      { numeral: 'I', deanName: 'Rev. A. Dean <V.F.>', deanPhone: '555-0100' },
      { numeral: 'II', deanName: null, deanPhone: null },
    ];
    this.owner.lookup('service:store').query = async (type, params) => {
      if (type === 'dean') return this.deans;
      this.queries.push({ type, params });
      return this.locations;
    };

    this.searchFor = async (address, result) => {
      this.google.geocodeResponse = { results: [result], status: 'OK' };
      await fillIn('#address', address);
      await click('.search button');
    };

    this.renderMap = async () => {
      await render(<template><ParishBoundaries /></template>);
      await waitUntil(() => this.google.layers.length === 2);
      await waitUntil(() =>
        this.google.layers.every(({ features }) => features),
      );
      await settled();
      [this.map] = this.google.maps;
      [this.parishes, this.deaneries] = this.google.layers;
      [this.infoWindow] = this.google.infoWindows;
    };

    // The component waits a second after the map moves before it searches.
    this.moveMap = async () => {
      this.map.trigger('bounds_changed');
      await waitUntil(() => this.google.markers.length === LOCATIONS.length, {
        timeout: 3000,
      });
    };
  });

  test('it shows the parish boundaries first', async function (assert) {
    await this.renderMap();

    assert.dom('h1').hasText('Find your Parish');
    assert.dom('#parishes').isChecked();
    assert.dom('#schools').isNotChecked();
    assert.dom('#offices').isNotChecked();
    assert.strictEqual(this.parishes.map, this.map);
    assert.strictEqual(this.deaneries.map, null);
  });

  test('the layers stay out of the way until they are asked for', async function (assert) {
    await this.renderMap();
    assert.dom('#layers').isNotVisible();
    assert.dom('.layers-button').hasAria('expanded', 'false');

    await click('.layers-button');
    assert.dom('#layers').isVisible();
    assert.dom('#layers').includesText('Deaneries');
    assert.dom('.layers-button').hasAria('expanded', 'true');

    await click('.layers-button');
    assert.dom('#layers').isNotVisible();
  });

  test('it switches between parish boundaries and deaneries', async function (assert) {
    await this.renderMap();
    assert.dom('#show-parishes').isChecked();

    await click('#show-deaneries');
    assert.dom('#show-deaneries').isChecked();
    assert.strictEqual(this.parishes.map, null);
    assert.strictEqual(this.deaneries.map, this.map);

    await click('#show-parishes');
    assert.dom('#show-parishes').isChecked();
    assert.strictEqual(this.parishes.map, this.map);
    assert.strictEqual(this.deaneries.map, null);
  });

  test('clicking a parish highlights it and shows its card', async function (assert) {
    await this.renderMap();
    const { id } = this.parishes.features.find(
      ({ properties }) => properties.name === 'St. Clement of Rome Parish',
    );
    const feature = fakeFeature({}, id);
    const other = fakeFeature({}, id + 1);
    const quiet = this.parishes.style(other);
    assert.deepEqual(this.parishes.style(feature), quiet);

    this.parishes.trigger('click', { feature });
    await settled();

    assert.dom('.parish-card h2').hasText('St. Clement of Rome Parish');
    assert.dom('.parish-card-main').hasText('Mass times and parish details');
    assert.dom('.parish-card-welcome').doesNotExist();
    assert.true(this.parishes.style(feature).fillOpacity > quiet.fillOpacity);
    assert.deepEqual(this.parishes.style(other), quiet);
    assert.deepEqual(this.deaneries.style(feature), quiet);

    await click('.parish-card .notice-close');
    assert.dom('.parish-card').doesNotExist();
    assert.deepEqual(this.parishes.style(feature), quiet);
  });

  test('the web address follows the parish that is showing', async function (assert) {
    await this.renderMap();
    const id = this.parishes.features.findIndex(
      ({ properties }) => properties.name === 'St. Clement of Rome Parish',
    );

    this.parishes.trigger('click', { feature: fakeFeature({}, id) });
    await settled();
    assert.strictEqual(this.link.slug, 'st-clement-of-rome-parish');

    await click('.parish-card .notice-close');
    assert.strictEqual(this.link.slug, null);
  });

  test('a link to a parish opens it, and Back closes it again', async function (assert) {
    this.locationPermission = 'granted';
    this.position = { latitude: 29.95, longitude: -90.07 };
    this.link.slug = 'st-clement-of-rome-parish';
    await this.renderMap();

    assert.dom('.parish-card h2').hasText('St. Clement of Rome Parish');
    assert.dom('.parish-card-intro').hasText('Selected parish');
    assert.strictEqual(this.locationRequests, 0, 'the link wins');
    const { south, north } = this.map.fittedTo;
    assert.true(south < north);

    this.link.changeTo(null);
    await settled();
    assert.dom('.parish-card').doesNotExist();

    this.link.changeTo('no-such-parish');
    await settled();
    assert.dom('.parish-card').doesNotExist();
    assert.strictEqual(this.link.slug, null, 'the address is put right');
  });

  test('Share hands the parish link to the phone, or copies it', async function (assert) {
    const shared = [];
    const copied = [];
    const { share, clipboard } = navigator;
    const set = (name, value) =>
      Object.defineProperty(navigator, name, { configurable: true, value });
    set('share', async (data) => shared.push(data));
    set('clipboard', { writeText: async (text) => copied.push(text) });
    const url = 'https://map.example/parish/st-clement-of-rome-parish';

    try {
      this.link.slug = 'st-clement-of-rome-parish';
      await this.renderMap();

      await click('.share');
      assert.deepEqual(shared, [{ title: 'St. Clement of Rome Parish', url }]);
      assert.dom('.share-note').hasNoText();

      set('share', undefined);
      await click('.share');
      assert.deepEqual(copied, [url]);
      assert.dom('.share-note').hasText('Link copied.');
    } finally {
      set('share', share);
      set('clipboard', clipboard);
    }
  });

  test('clicking a deanery shows its dean', async function (assert) {
    await this.renderMap();
    const open = async (name) => {
      this.deaneries.trigger('click', {
        feature: fakeFeature({ name }),
        latLng: 'deanery position',
      });
      await settled();
      return [...this.infoWindow.content.children].map((el) => el.textContent);
    };

    assert.deepEqual(await open('Deanery I - Cathedral'), [
      'Deanery I - Cathedral',
      'Dean: Rev. A. Dean <V.F.>',
      '555-0100',
    ]);
    assert.strictEqual(this.infoWindow.position, 'deanery position');
    assert.strictEqual(this.infoWindow.openedOn, this.map);

    for (const name of ['Deanery II - City Park', 'Deanery III - Uptown']) {
      assert.deepEqual(await open(name), [name], 'no dean is known');
    }
  });

  test('the deanery whose popup is open is tinted', async function (assert) {
    await this.renderMap();
    await click('#show-deaneries');
    const uptown = fakeFeature({ name: 'Deanery III - Uptown' });
    const cathedral = fakeFeature({ name: 'Deanery I - Cathedral' });
    const quiet = this.deaneries.style(uptown);
    const pick = (feature) =>
      this.deaneries.trigger('click', { feature, latLng: 'somewhere' });

    pick(uptown);
    assert.true(this.deaneries.style(uptown).fillOpacity > quiet.fillOpacity);
    assert.deepEqual(this.deaneries.style(cathedral), quiet);

    pick(cathedral);
    assert.deepEqual(this.deaneries.style(uptown), quiet, 'one at a time');
    assert.notDeepEqual(this.deaneries.style(cathedral), quiet);

    this.infoWindow.trigger('closeclick');
    assert.deepEqual(this.deaneries.style(cathedral), quiet);

    pick(uptown);
    await click('#show-parishes');
    assert.strictEqual(this.infoWindow.openedOn, null);
    assert.deepEqual(this.deaneries.style(uptown), quiet);
  });

  test('a deanery still opens when the deans cannot load', async function (assert) {
    const store = this.owner.lookup('service:store');
    const { query } = store;
    store.query = async (type, params) => {
      if (type === 'dean') throw new Error('offline');
      return query(type, params);
    };
    await this.renderMap();

    this.deaneries.trigger('click', {
      feature: fakeFeature({ name: 'Deanery I - Cathedral' }),
    });
    await settled();

    assert.strictEqual(
      this.infoWindow.content.textContent,
      'Deanery I - Cathedral',
    );
    assert.strictEqual(this.infoWindow.openedOn, this.map);
  });

  test('it searches once after the map stops moving', async function (assert) {
    await this.renderMap();
    this.map.trigger('bounds_changed');
    this.map.trigger('bounds_changed');
    await this.moveMap();

    assert.strictEqual(this.queries.length, 1);
    const { type, params } = this.queries[0];
    assert.strictEqual(type, 'location');
    assert.deepEqual(params.types, ['parish']);
    assert.strictEqual(params.lat, 29.987571);
    assert.strictEqual(params.lng, -90.210292);
    // The distance in miles to a corner 0.1 degrees north and east.
    assert.closeTo(params.distance, 9.15, 0.1);
  });

  test('the checkboxes show and hide each type of marker', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [parish, school, office] = this.google.markers;
    assert.strictEqual(parish.map, this.map);
    assert.notOk(school.map);
    assert.notOk(office.map);

    await click('#schools');
    await click('#offices');
    assert.strictEqual(school.map, this.map);
    assert.strictEqual(office.map, this.map);
    assert.deepEqual(this.queries.at(-1).params.types, [
      'parish',
      'school',
      'office',
    ]);

    await click('#parishes');
    assert.strictEqual(parish.map, null);
    assert.strictEqual(
      this.google.markers.length,
      3,
      'locations already on the map are not added again',
    );
  });

  test('clicking a marker shows the location, not the shape under it', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [marker] = this.google.markers;

    marker.trigger('gmp-click');
    this.parishes.trigger('click', {
      feature: fakeFeature({}, 0),
    });

    assert.dom('h2', this.infoWindow.content).includesText('St. Rita');
    assert.dom('p', this.infoWindow.content).includesText('7100 Jefferson Hwy');
    assert.dom('img', this.infoWindow.content).doesNotExist();
    assert.dom('.parish-card').doesNotExist();
    assert.strictEqual(this.infoWindow.anchor, marker);
  });

  test('each pin is drawn for its kind of place and carries its name', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [church, school, office] = this.google.markers;

    assert.dom(church.content).hasClass('pin-parish');
    assert.dom(school.content).hasClass('pin-school');
    assert.dom(office.content).hasClass('pin-office');
    assert.dom('svg', church.content).hasAttribute('aria-hidden', 'true');
    assert.dom('img', church.content).doesNotExist();
    assert.strictEqual(church.title, 'St. Rita - Harahan');
    assert.strictEqual(school.title, 'St. Rita School');
    assert.strictEqual(office.title, 'Chancery');
  });

  test('the church of the parish that is showing stands out', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [church, school] = this.google.markers;
    assert.dom(church.content).doesNotHaveClass('pin-selected');

    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['premise'],
    });
    await settled();

    assert.dom('.parish-card h2').hasText('St. Rita Parish');
    assert.dom(church.content).hasClass('pin-selected');
    assert.true(church.zIndex > 0, 'in front of the other pins');
    assert.dom(school.content).doesNotHaveClass('pin-selected');
    assert.false(
      this.google.grouped.has(church),
      'kept out of the numbered groups',
    );
    assert.strictEqual(church.map, this.map);

    await click('#parishes');
    assert.strictEqual(church.map, null, 'hidden with the other churches');
    await click('#parishes');
    assert.strictEqual(church.map, this.map);

    await click('.parish-card .notice-close');
    assert.true(this.google.grouped.has(church));
    assert.strictEqual(church.map, this.map);
    assert.dom(church.content).doesNotHaveClass('pin-selected');
    assert.strictEqual(church.zIndex, null);
  });

  test('a church pin that arrives after its parish was picked stands out', async function (assert) {
    await this.renderMap();
    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['premise'],
    });
    await settled();

    this.map.trigger('bounds_changed');
    await waitUntil(() => this.google.markers.length === LOCATIONS.length + 1, {
      timeout: 3000,
    });
    await settled();

    const church = this.google.markers.find(
      ({ title }) => title === 'St. Rita - Harahan',
    );
    assert.dom(church.content).hasClass('pin-selected');
  });

  test('a school popup links to its website and the School Finder', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [church, school, office] = this.google.markers;
    const links = () =>
      [...this.infoWindow.content.querySelectorAll('.pin-links a')].map(
        ({ textContent, href }) => [textContent, href],
      );

    school.trigger('gmp-click');
    assert.deepEqual(links(), [
      ['School website', 'https://school.example.org/'],
      ['School Finder', 'https://nolacatholic.org/schoolfinder#18979'],
    ]);
    assert
      .dom('h2 a', this.infoWindow.content)
      .hasAttribute('href', 'https://school.example.org');

    church.trigger('gmp-click');
    assert.deepEqual(links(), [], 'churches have none');
    office.trigger('gmp-click');
    assert.deepEqual(links(), [], 'this office has no website');
  });

  test('a church popup shows its photo, unless the photo fails to load', async function (assert) {
    this.locations = WITH_CAMERAS;
    await this.renderMap();
    await this.moveMap();
    this.google.photo = { src: PIXEL, link: 'https://example.com/look' };

    this.google.markers[0].trigger('gmp-click');
    const { content } = this.infoWindow;
    assert.dom('.pin-photo', content).exists('its space is there right away');
    await waitUntil(() => content.querySelector('.pin-photo').href);

    assert
      .dom('.pin-photo', content)
      .hasText('Look around in Street View')
      .hasAttribute('href', 'https://example.com/look');

    content.querySelector('img').dispatchEvent(new Event('error'));
    assert.dom('.pin-photo', content).doesNotExist();
    assert.dom('h2', content).includesText('St. Rita');
  });

  test('a church popup has no gap when Google has no photo', async function (assert) {
    this.locations = WITH_CAMERAS;
    await this.renderMap();
    await this.moveMap();

    this.google.markers[0].trigger('gmp-click');
    const { content } = this.infoWindow;
    await waitUntil(() => !content.querySelector('.pin-photo'));

    assert.dom('h2', content).includesText('St. Rita');
  });

  test('a school popup shows its photo, but an office without a camera has none', async function (assert) {
    this.locations = WITH_CAMERAS;
    this.google.photo = { src: PIXEL, link: 'https://example.com/look' };
    await this.renderMap();
    await this.moveMap();
    const [, school, office] = this.google.markers;

    school.trigger('gmp-click');
    const { content } = this.infoWindow;
    await waitUntil(() => content.querySelector('.pin-photo').href);
    assert.dom('.pin-photo img', content).hasAttribute('src', PIXEL);

    office.trigger('gmp-click');
    assert.dom('h2', this.infoWindow.content).hasText('Chancery');
    assert.dom('.pin-photo', this.infoWindow.content).doesNotExist();
  });

  test('clicking a group of pins zooms in to it, not to the shape under it', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const { onClusterClick } = this.google.groupPins;
    const group = fakeGroup(this.google.markers, { lat: 0.01, lng: 0 });

    onClusterClick({}, group);
    this.parishes.trigger('click', { feature: fakeFeature({}, 0) });

    assert.strictEqual(this.map.fittedTo, group.bounds);
    assert.dom('.parish-card').doesNotExist();
    assert.notOk(this.infoWindow.openedOn);
  });

  test('clicking a group in one place lists what is there', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const [, school, office] = this.google.markers;
    const group = fakeGroup([school, office], { lat: 0, lng: 0.0005 });

    this.google.groupPins.onClusterClick({}, group);

    assert.strictEqual(this.map.fittedTo, undefined);
    assert.strictEqual(this.infoWindow.anchor, group.marker);
    const list = document.createElement('div');
    list.innerHTML = this.infoWindow.content;
    assert.dom('h2', list).hasText('2 places here');
    assert.deepEqual(
      [...list.querySelectorAll('a')].map((link) => link.textContent),
      ['Chancery', 'St. Rita School'],
    );
  });

  test('a group shows how many pins are in it', async function (assert) {
    await this.renderMap();
    const position = { lat: 29.95, lng: -90.07 };
    const marker = this.google.groupPins.renderer.render({
      count: 17,
      position,
    });

    assert.dom(marker.content).hasText('17');
    assert.strictEqual(marker.position, position);
    assert.true(marker.title.includes('17 places'));
  });

  test('it says so when the locations cannot load', async function (assert) {
    await this.renderMap();
    this.owner.lookup('service:store').query = async () => {
      throw new Error('offline');
    };

    await click('#schools');

    assert.dom('.map-message').includesText('We couldn’t load');
  });

  test('it says so when the map cannot load', async function (assert) {
    this.owner.lookup('service:google-maps').load = () =>
      Promise.reject(new Error('blocked'));
    await render(<template><ParishBoundaries /></template>);

    assert.dom('.map-message').includesText('The map couldn’t load');
    assert.dom('.search button').isDisabled();
  });

  test('searching for an address shows its parish', async function (assert) {
    await this.renderMap();
    const location = latLng({ lat: 29.9571, lng: -90.111 });
    await this.searchFor('7887 Walmsley Ave', {
      geometry: { location },
      formatted_address: '7887 Walmsley Ave, New Orleans, LA 70125, USA',
      types: ['street_address'],
    });

    assert.deepEqual(this.google.geocodeRequests, [
      { address: '7887 Walmsley Ave, Louisiana' },
    ]);
    assert.strictEqual(this.map.center, location);
    assert.strictEqual(this.map.zoom, 14);
    assert.strictEqual(this.google.markers[0].position, location);
    assert
      .dom('.parish-card-intro')
      .hasText('7887 Walmsley Ave, New Orleans, LA 70125 is in');
    assert.dom('.parish-card h2').hasText('St. Rita Parish');
    // The only St. Rita church in this test is the one in Harahan, which is
    // offered as a church nearby but not as this parish's own.
    assert.dom('.parish-card-links').doesNotIncludeText('Get directions');
    assert.dom('.nearby-list').includesText('St. Rita - Harahan');
  });

  test('the marker for an address stays behind the church pins', async function (assert) {
    await this.renderMap();
    await this.moveMap();
    const location = latLng({ lat: 29.95, lng: -90.2 });
    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['street_address'],
    });

    const searched = this.google.markers.at(-1);
    assert.strictEqual(searched.position, location);
    assert.dom(searched.content).hasClass('pin-here');
    assert.strictEqual(searched.title, 'The place you searched for');
    // Google stacks the church pins by their place on the screen, in pixels.
    assert.true(searched.zIndex < -10000);
  });

  test('the card shows the church and directions to it', async function (assert) {
    await this.renderMap();
    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['premise'],
    });

    assert.dom('.parish-card h2').hasText('St. Rita Parish');
    assert.dom('.parish-card').includesText('Harahan, LA 70123');
    assert
      .dom('.parish-card-links a')
      .hasAttribute(
        'href',
        'https://www.google.com/maps/dir/?api=1&destination=7100%20Jefferson%20Hwy%2C%20Harahan%2C%20LA%2070123',
      );
  });

  test('the card has no website link for a parish without one', async function (assert) {
    const search = () =>
      this.searchFor('7100 Jefferson Hwy', {
        geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
        formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
        types: ['premise'],
      });
    const links = () =>
      [...document.querySelectorAll('.parish-card-links a')].map(
        (link) => link.textContent,
      );

    await this.renderMap();
    await search();
    assert.deepEqual(links(), ['Get directions']);
  });

  test('the card has a link that calls the parish office', async function (assert) {
    this.locations = LOCATIONS.map((location) =>
      location.type === 'Parish'
        ? { ...location, phone: '(504) 555-0100' }
        : location,
    );
    await this.renderMap();
    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['premise'],
    });

    assert
      .dom('.parish-card-links a')
      .hasText('Call (504) 555-0100')
      .hasAttribute('href', 'tel:+15045550100');
  });

  test('the card links to a parish website from the API', async function (assert) {
    this.locations = LOCATIONS.map((location) =>
      location.type === 'Parish'
        ? { ...location, website: 'https://parish.example.org' }
        : location,
    );
    await this.renderMap();
    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['premise'],
    });

    assert
      .dom('.parish-card-links a:last-of-type')
      .hasText('Parish website')
      .hasAttribute('href', 'https://parish.example.org');
  });

  test('the card shows a photo of the church at the visitor’s location', async function (assert) {
    this.locations = WITH_CAMERAS;
    this.google.photo = { src: PIXEL, link: 'https://example.com/look' };
    this.position = { latitude: 29.95, longitude: -90.2 };
    await this.renderMap();
    await click('button.secondary');
    await waitUntil(
      () => document.querySelector('.parish-card .pin-photo')?.href,
    );

    assert.dom('.parish-card .pin-photo').exists({ count: 1 });
    assert
      .dom('.parish-card .pin-photo')
      .hasText('Look around in Street View')
      .hasAttribute('href', 'https://example.com/look');
    assert.dom('.parish-card img').hasAttribute('src', PIXEL);

    await click('.parish-card .notice-close');
    assert.dom('.pin-photo').doesNotExist();
  });

  test('the card has no photo of a church without one', async function (assert) {
    await this.renderMap();
    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['premise'],
    });

    assert.dom('.parish-card').includesText('Harahan, LA 70123');
    assert.dom('.parish-card img').doesNotExist();
  });

  // Opens a link to a parish on a screen of the given kind.
  async function openLink(context, phone) {
    const { matchMedia } = window;
    window.matchMedia = () => ({ matches: phone });
    try {
      context.link.slug = 'st-clement-of-rome-parish';
      await context.renderMap();
    } finally {
      window.matchMedia = matchMedia;
    }
  }

  test('on a phone a linked parish is fitted above the card', async function (assert) {
    await openLink(this, true);

    assert.dom('.parish-card h2').hasText('St. Clement of Rome Parish');
    assert.true(this.map.fitPadding.bottom > 0);
    assert.strictEqual(
      this.map.options.mapTypeControlOptions.position,
      'left bottom',
      'the map buttons are out of the way of a popup',
    );
  });

  test('on a wide screen a linked parish uses the whole map', async function (assert) {
    await openLink(this, false);

    assert.ok(this.map.fittedTo);
    assert.strictEqual(this.map.fitPadding, undefined);
    assert.strictEqual(this.map.options.mapTypeControlOptions, undefined);
  });

  // Finds the visitor on a screen of the given kind, with the middle of the map,
  // where the marker is, below the top of the card.
  async function locateUnderCard(context, phone) {
    const { matchMedia } = window;
    window.matchMedia = () => ({ matches: phone });
    try {
      context.position = { latitude: 29.95, longitude: -90.2 };
      await context.renderMap();
      document.querySelector('.parish-map').getBoundingClientRect = () => ({
        top: window.innerHeight,
        height: 400,
      });
      await click('button.secondary');
    } finally {
      window.matchMedia = matchMedia;
    }
  }

  test('on a phone the map moves so the card does not hide the visitor', async function (assert) {
    await locateUnderCard(this, true);

    assert.dom('.parish-card').includesText('Harahan');
    assert.true(this.map.pannedBy.y > 0);
  });

  test('on a computer the map stays on the visitor', async function (assert) {
    await locateUnderCard(this, false);

    assert.dom('.parish-card').includesText('Harahan');
    assert.strictEqual(this.map.pannedBy, undefined);
  });

  test('a ZIP code lists the parishes in it, and one opens from the list', async function (assert) {
    const viewport = { south: 30.42, west: -90.2, north: 30.55, east: -90.0 };
    await this.renderMap();
    await this.searchFor('70433', {
      geometry: { location: latLng({ lat: 30.47, lng: -90.1 }), viewport },
      formatted_address: 'Covington, LA 70433, USA',
      types: ['postal_code'],
    });

    assert.dom('.parish-card-intro').doesNotExist();
    assert.dom('[role="status"]').includesText('Add a street address');
    assert.deepEqual(this.map.fittedTo, viewport);
    assert.dom('.nearby-card h2').hasText('Parishes in and around this area');
    const names = [...document.querySelectorAll('.nearby-list button')].map(
      (button) => button.textContent.trim(),
    );
    assert.true(names.length > 1, names.join(', '));
    assert.true(names.length <= 8);

    // The parishes listed are tinted on the map, and no others.
    const styleOf = (id) => this.parishes.style(fakeFeature({}, id));
    const idOf = (name) =>
      this.parishes.features.find(({ properties }) => properties.name === name)
        .id;
    const unlisted = this.parishes.features.find(
      ({ properties }) => !names.includes(properties.name),
    );
    const quiet = styleOf(unlisted.id);
    const tinted = styleOf(idOf(names[0]));
    assert.true(tinted.fillOpacity > quiet.fillOpacity);
    assert.deepEqual(styleOf(idOf(names[1])), tinted);
    assert.strictEqual(this.link.slug, null, 'none is selected');

    // Pointing at one in the list, or reaching it by keyboard, picks it out.
    const second = document.querySelectorAll('.nearby-list button')[1];
    await triggerEvent(second, 'mouseenter');
    assert.true(styleOf(idOf(names[1])).fillOpacity > tinted.fillOpacity);
    assert.deepEqual(styleOf(idOf(names[0])), tinted);
    await triggerEvent(second, 'mouseleave');
    assert.deepEqual(styleOf(idOf(names[1])), tinted);
    await focus(second);
    assert.true(styleOf(idOf(names[1])).fillOpacity > tinted.fillOpacity);
    await blur(second);
    assert.deepEqual(styleOf(idOf(names[1])), tinted);

    await click('.nearby-list button');
    assert.deepEqual(styleOf(idOf(names[1])), quiet, 'the tint goes');
    assert.dom('.nearby-card').doesNotExist();
    assert.dom('.parish-card-intro').hasText('Selected parish');
    assert.dom('.parish-card h2').hasText(names[0]);
  });

  test('a ZIP code inside one parish shows that parish', async function (assert) {
    const viewport = {
      south: 29.9495,
      west: -90.2005,
      north: 29.9505,
      east: -90.1995,
    };
    await this.renderMap();
    await this.searchFor('70123', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }), viewport },
      formatted_address: 'Harahan, LA 70123, USA',
      types: ['postal_code'],
    });

    assert.deepEqual(this.map.fittedTo, viewport);
    assert.dom('.nearby-card').doesNotExist();
    assert.dom('[role="status"]').doesNotIncludeText('Add a street address');
    assert.dom('.parish-card-intro').hasText('Harahan, LA 70123 is in');
    assert.dom('.parish-card').includesText('Harahan');
    assert.true(Boolean(this.link.slug));
  });

  test('a whole city lists the closest parishes and counts the rest', async function (assert) {
    await this.renderMap();
    await this.searchFor('New Orleans', {
      geometry: {
        location: latLng({ lat: 29.95, lng: -90.07 }),
        viewport: { south: 29.87, west: -90.14, north: 30.2, east: -89.63 },
      },
      formatted_address: 'New Orleans, LA, USA',
      types: ['locality'],
    });

    assert.dom('.nearby-list button').exists({ count: 8 });
    assert.dom('.nearby-card').includesText('more. Add a street address');
  });

  test('outside every boundary it offers the nearest churches', async function (assert) {
    await this.renderMap();
    await this.searchFor('the lake', {
      geometry: { location: latLng({ lat: 30.15, lng: -90.1 }) },
      formatted_address: 'Lake Pontchartrain, Louisiana, USA',
      types: ['establishment'],
    });

    assert.dom('.parish-card-intro').doesNotExist();
    assert.dom('[role="status"]').includesText('isn’t inside a parish');
    assert.dom('.nearby-card h2').hasText('Nearest churches');
    assert.dom('.nearby-list li').exists({ count: 1 }, 'the only church');
    assert.dom('.nearby-list li').includesText('St. Rita - Harahan');
    assert.dom('.nearby-distance').hasText('15 mi');

    await click('.nearby-list button');
    assert.dom('.nearby-card').doesNotExist();
    assert.dom('.parish-card h2').hasText('St. Rita Parish');
    assert.deepEqual(this.map.pannedTo, { lat: 29.95, lng: -90.2 });
  });

  test('the card also offers the next closest churches', async function (assert) {
    this.locations = [
      ...LOCATIONS,
      {
        id: '9',
        type: 'Parish',
        name: 'Somewhere Else',
        lat: 29.98,
        lng: -90.15,
      },
    ];
    await this.renderMap();
    await this.searchFor('7100 Jefferson Hwy', {
      geometry: { location: latLng({ lat: 29.95, lng: -90.2 }) },
      formatted_address: '7100 Jefferson Hwy, Harahan, LA 70123, USA',
      types: ['premise'],
    });

    assert.dom('.parish-card h3').hasText('Also nearby');
    assert.dom('.nearby-list li').exists({ count: 1 }, 'not its own church');
    assert.dom('.nearby-list li').includesText('Somewhere Else');
    assert.dom('.nearby-distance').hasText('3.6 mi');
  });

  test('a failed address search explains what to do', async function (assert) {
    await this.renderMap();

    await click('.search button');
    assert.dom('[role="status"]').includesText('Type an address');
    assert.strictEqual(this.google.geocodeRequests.length, 0);

    await fillIn('#address', 'nowhere');
    await click('.search button');
    assert.dom('[role="status"]').includesText('We couldn’t find that address');

    this.google.geocodeResponse = {
      results: [{ types: ['administrative_area_level_1', 'political'] }],
      status: 'OK',
    };
    await click('.search button');
    assert.dom('[role="status"]').includesText('We couldn’t find that address');

    this.google.geocodeResponse = { results: [], status: 'OVER_QUERY_LIMIT' };
    await click('.search button');
    assert.dom('[role="status"]').includesText('isn’t working right now');
    assert.strictEqual(this.google.markers.length, 0);
  });

  test('it only asks for a location when the visitor wants it', async function (assert) {
    this.position = { latitude: 29.95, longitude: -90.07 };
    await this.renderMap();
    assert.strictEqual(this.locationRequests, 0);
    assert.dom('.notice').doesNotExist();

    await click('button.secondary');
    assert.strictEqual(this.locationRequests, 1);
    assert.deepEqual(this.map.center, { lat: 29.95, lng: -90.07 });
    assert.deepEqual(this.google.markers[0].position, this.map.center);
    assert.strictEqual(this.google.markers[0].title, 'Your location');
    assert.dom('.parish-card-intro').hasText('Your parish is');
    assert.dom('.parish-card-welcome').hasText('You’re welcome here.');
  });

  test('it centers right away on a visitor who already allowed it', async function (assert) {
    this.locationPermission = 'granted';
    this.position = { latitude: 29.95, longitude: -90.07 };
    await this.renderMap();

    assert.deepEqual(this.map.center, { lat: 29.95, lng: -90.07 });
  });

  test('it explains what to do when location is blocked', async function (assert) {
    this.locationPermission = 'denied';
    await this.renderMap();
    assert.dom('.notice').includesText('We can’t see your location');
    assert.dom('.notice').includesText('typing your address');

    await click('.notice-close');
    assert.dom('.notice').doesNotExist();

    this.locationError = 1;
    await click('button.secondary');
    assert.dom('.notice').includesText('set Location to Allow');
  });

  test('it explains when the device cannot find a location', async function (assert) {
    this.locationError = 2;
    await this.renderMap();
    await click('button.secondary');

    assert.dom('.notice').includesText('We couldn’t find your location');
  });

  for (const [city, latitude, longitude, nearby] of [
    ['Grand Isle', 29.236, -89.987, true],
    ['Bogalusa', 30.791, -89.849, true],
    ['Houston', 29.76, -95.37, false],
    ['Chicago', 41.88, -87.63, false],
  ]) {
    test(`a visitor in ${city} is ${nearby ? 'nearby' : 'outside the area'}`, async function (assert) {
      this.position = { latitude, longitude };
      await this.renderMap();
      await click('button.secondary');

      assert.dom('.notice').exists({ count: nearby ? 0 : 1 });
      assert.deepEqual(
        this.map.center,
        nearby
          ? { lat: latitude, lng: longitude }
          : { lat: 29.987571, lng: -90.210292 },
      );
    });
  }

  test('it uses the shapes and the parish links from the API', async function (assert) {
    const square = {
      type: 'Polygon',
      coordinates: [
        [
          [-90.1, 29.9],
          [-90, 29.9],
          [-90, 30],
          [-90.1, 29.9],
        ],
      ],
    };
    const shape = (name, locationId) => ({
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          id: 57,
          properties: { name, locationId },
          geometry: square,
        },
      ],
    });
    this.shapes = {
      parishes: shape('A New Name', 1),
      deaneries: shape('Deanery I - New'),
    };
    await this.renderMap();

    assert.strictEqual(this.parishes.features.length, 1);
    assert.strictEqual(
      this.deaneries.features[0].properties.name,
      'Deanery I - New',
    );

    const { id } = this.parishes.features[0];
    this.parishes.trigger('click', { feature: fakeFeature({}, id) });
    await settled();
    assert.dom('.parish-card h2').hasText('A New Name');
    assert.dom('.parish-card').includesText('7100 Jefferson Hwy');
  });

  test('it shows its own copy of the shapes when the API fails', async function (assert) {
    await this.renderMap();

    assert.deepEqual(this.shapeRequests.sort(), ['deaneries', 'parishes']);
    assert.strictEqual(this.parishes.features.length, 96);
    assert.strictEqual(this.deaneries.features.length, 10);
    assert.dom('.map-message').doesNotExist();
  });

  test('its own copies of the shapes are valid', async function (assert) {
    for (const url of ['/parish_boundaries12232026.json', '/deaneries.json']) {
      const response = await fetch(url);
      assert.true(response.ok, `${url} exists`);
      const { type, features } = await response.json();
      assert.strictEqual(type, 'FeatureCollection');
      assert.true(features.length > 0, `${url} has shapes`);

      const problems = features.flatMap(findProblems);
      assert.deepEqual(problems, [], `${url} has no invalid shapes`);
    }
  });

  test('each deanery has its own numeral, which is how its dean is found', async function (assert) {
    const response = await fetch('/deaneries.json');
    const { features } = await response.json();
    const numerals = features
      .map(
        ({ properties }) => properties.name.match(/^Deanery ([IVX]+)\b/)?.[1],
      )
      .filter(Boolean);

    assert.strictEqual(new Set(numerals).size, features.length);
  });
});

function findProblems({ properties, geometry }, index) {
  const label = `${index}: ${properties.name}`;
  const problems = [];

  if (!properties.name?.trim()) problems.push(`${label} has no name`);

  const polygons = {
    Polygon: [geometry.coordinates],
    MultiPolygon: geometry.coordinates,
  }[geometry.type];
  if (!polygons) return [...problems, `${label} is a ${geometry.type}`];

  for (const ring of polygons.flat()) {
    const [first, last] = [ring[0], ring.at(-1)];
    if (ring.length < 4 || first[0] !== last[0] || first[1] !== last[1]) {
      problems.push(`${label} is not a closed shape`);
    }
    // GeoJSON is longitude first; swapped coordinates would fail here.
    if (
      !ring.every(
        ([lng, lat]) => lng > -92 && lng < -88 && lat > 28 && lat < 32,
      )
    ) {
      problems.push(`${label} is outside southeast Louisiana`);
    }
  }
  return problems;
}
