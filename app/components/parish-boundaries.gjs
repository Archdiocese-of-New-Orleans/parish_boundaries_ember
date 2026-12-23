import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { task, timeout } from 'ember-concurrency';
import { modifier } from 'ember-modifier';
import ENV from '../config/environment';
import { on } from '@ember/modifier';

const HOW_TO_ALLOW =
  'To use your location instead, open the site settings in your browser (usually the icon beside the web address), set Location to Allow, then reload this page.';

const PERMISSION_DENIED = 1;

const NOTICES = {
  denied: {
    title: 'We can’t see your location',
    text: 'That’s okay. You can still find your parish by typing your address in the search box above.',
    help: HOW_TO_ALLOW,
  },
  unavailable: {
    title: 'We couldn’t find your location',
    text: 'Your device didn’t tell us where you are. Try again, or type your address in the search box above.',
  },
  outside: {
    title: 'You seem to be outside our area',
    text: 'This map covers the Archdiocese of New Orleans. To look up a parish here, type an address in the search box above.',
  },
};

export default class ParishBoundariesComponent extends Component {
  <template>
    <div class="finder">
      <section class="finder-panel">
        <h1>Find your Parish</h1>

        <form class="search" {{on "submit" this.search}}>
          <label for="address">Address or place</label>
          <div class="search-row">
            <input
              id="address"
              type="text"
              placeholder="Street address, city or ZIP"
              enterkeyhint="search"
              {{on "input" this.addressChanged}}
            />
            <button type="submit" class="primary" disabled={{this.isNotReady}}>
              Search
            </button>
          </div>
        </form>

        <button
          type="button"
          class="secondary"
          disabled={{this.isNotReady}}
          {{on "click" this.locate}}
        >
          Use my location
        </button>
        <p class="hint">
          Your browser will ask for permission. Choose
          <strong>Allow</strong>
          to center the map on you. We only use it to show parishes near you.
        </p>

        <div role="status">
          {{#if this.statusMessage}}
            <p class="status">{{this.statusMessage}}</p>
          {{/if}}
          {{#if this.notice}}
            <div class="notice">
              <h2>{{this.notice.title}}</h2>
              <p>{{this.notice.text}}</p>
              {{#if this.notice.help}}
                <p>{{this.notice.help}}</p>
              {{/if}}
              <button
                type="button"
                class="notice-close"
                aria-label="Close message"
                {{on "click" this.closeNotice}}
              >
                ×
              </button>
            </div>
          {{/if}}
        </div>

        <fieldset class="switch">
          <legend>Boundaries</legend>
          <div class="switch-options">
            <input
              type="radio"
              id="show-parishes"
              name="boundaries"
              checked={{this.boundaries}}
              {{on "change" this.showParishes}}
            />
            <label for="show-parishes">Parishes</label>
            <input
              type="radio"
              id="show-deaneries"
              name="boundaries"
              checked={{this.isShowingDeaneries}}
              {{on "change" this.showDeaneries}}
            />
            <label for="show-deaneries">Deaneries</label>
          </div>
        </fieldset>

        <fieldset class="checks">
          <legend>Show on map</legend>
          <label for="parishes">
            <input
              type="checkbox"
              id="parishes"
              checked={{this.isParishesChecked}}
              {{on "change" this.parishesSelected}}
            />
            Churches
          </label>
          <label for="schools">
            <input
              type="checkbox"
              id="schools"
              checked={{this.isSchoolsChecked}}
              {{on "change" this.schoolsSelected}}
            />
            Schools
          </label>
          <label for="offices">
            <input
              type="checkbox"
              id="offices"
              checked={{this.isOfficesChecked}}
              {{on "change" this.officesSelected}}
            />
            Offices
          </label>
        </fieldset>
      </section>

      <div class="map-area">
        <div class="parish-map" {{this.mapModifier}}></div>
        {{#if this.mapMessage}}
          <p class="map-message">{{this.mapMessage}}</p>
        {{/if}}
      </div>
    </div>
  </template>
  @service store;
  @service googleMaps;

  map = null;
  mapElement = null;
  geocoder = null;
  infoWindow = null;
  deaneriesLayer = null;
  parishBoundariesLayer = null;
  markers = new Map();
  currentPositionMarker = null;
  currentDistance = null;

  @tracked isReady = false;
  @tracked statusMessage = null;
  @tracked mapMessage = null;
  @tracked notice = null;
  @tracked boundaries = true;
  @tracked isParishesChecked = true;
  @tracked isSchoolsChecked = false;
  @tracked isOfficesChecked = false;

  locations = [];

  mapModifier = modifier((element) => {
    this.setupMap(element);
  });

  async setupMap(element) {
    try {
      await this.googleMaps.load();
    } catch {
      this.mapMessage = 'The map couldn’t load. Please reload this page.';
      return;
    }
    this.mapElement = element;

    this.map = new google.maps.Map(element, {
      mapId: ENV.GOOGLE_MAP_ID,
      center: { lat: 29.987571, lng: -90.210292 },
      zoom: 12,
    });

    this.geocoder = new google.maps.Geocoder();
    this.infoWindow = new google.maps.InfoWindow();

    this.map.addListener('bounds_changed', () => this.boundsChanged.perform());

    this.setupDataLayers();
    this.isReady = true;
    this.checkLocationPermission();
  }

  setupDataLayers() {
    this.parishBoundariesLayer = new google.maps.Data({ map: this.map });
    this.parishBoundariesLayer.loadGeoJson('/parish_boundaries12232026.json');
    this.parishBoundariesLayer.setStyle((feature) => ({
      fillColor: feature.getProperty('fill'),
      fillOpacity: feature.getProperty('fill-opacity'),
      strokeColor: feature.getProperty('stroke'),
      strokeOpacity: feature.getProperty('stroke-opacity'),
      strokeWeight: feature.getProperty('stroke-width'),
    }));
    this.parishBoundariesLayer.addListener('click', (event) => {
      if (this._markerClicked) return;
      const name = event.feature.getProperty('name');
      this.infoWindow.setContent(`<strong>${name}</strong>`);
      this.infoWindow.setPosition(event.latLng);
      this.infoWindow.open(this.map);
    });

    this.deaneriesLayer = new google.maps.Data({ map: null });
    this.deaneriesLayer.loadGeoJson('/deaneries.json');
    this.deaneriesLayer.setStyle((feature) => ({
      fillColor: feature.getProperty('fill'),
      fillOpacity: feature.getProperty('fill-opacity'),
      strokeColor: feature.getProperty('stroke'),
      strokeOpacity: feature.getProperty('stroke-opacity'),
      strokeWeight: feature.getProperty('stroke-width'),
    }));
    this.deaneriesLayer.addListener('click', (event) => {
      if (this._markerClicked) return;
      const name = event.feature.getProperty('name');
      const description = event.feature.getProperty('description');
      const descHtml = description?.value ?? '';
      this.infoWindow.setContent(`<strong>${name}</strong>${descHtml}`);
      this.infoWindow.setPosition(event.latLng);
      this.infoWindow.open(this.map);
    });
  }

  createMarker(location) {
    const marker = new google.maps.marker.AdvancedMarkerElement({
      map: this.markerShouldShow(location) ? this.map : null,
      position: { lat: location.lat, lng: location.lng },
      content: location.iconImg,
    });

    marker.addListener('gmp-click', () => {
      this._markerClicked = true;
      this.infoWindow.setContent(`
        <div class="text-center">
          <h2><a href="https://nolacatholic.org/search?query=${encodeURIComponent(location.name)}" target="_blank">${location.name}</a></h2>
          <p>${location.address}${location.address_2 ? '<br>' + location.address_2 : ''}<br>
          <span>${location.city}, ${location.state} ${location.zip}</span></p>
        </div>
      `);
      this.infoWindow.open(this.map, marker);
      setTimeout(() => {
        this._markerClicked = false;
      }, 0);
    });

    this.markers.set(location.id, marker);
  }

  markerShouldShow(location) {
    switch (location.type) {
      case 'Parish':
        return this.isParishesChecked;
      case 'School':
        return this.isSchoolsChecked;
      case 'Office':
        return this.isOfficesChecked;
      default:
        return false;
    }
  }

  updateMarkerVisibility(type, visible) {
    for (const [id, marker] of this.markers) {
      const location = this.locations.find((l) => l.id === id);
      if (location?.type === type) {
        marker.map = visible ? this.map : null;
      }
    }
  }

  // Never opens the browser's permission prompt: that waits until the visitor
  // asks for it, so they know why they are being asked.
  async checkLocationPermission() {
    let permission;
    try {
      permission = await navigator.permissions.query({ name: 'geolocation' });
    } catch {
      return; // Older browsers can't say; the button still works.
    }
    if (permission.state === 'granted') this.locate();
    if (permission.state === 'denied') this.notice = NOTICES.denied;
  }

  @action
  locate() {
    this.notice = null;
    if (!navigator.geolocation) {
      this.notice = NOTICES.unavailable;
      return;
    }
    this.statusMessage = 'Finding your location…';
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        this.statusMessage = null;
        const position = { lat: coords.latitude, lng: coords.longitude };
        if (isNearby(position)) {
          this.showPosition(position);
        } else {
          this.notice = NOTICES.outside;
        }
      },
      (error) => {
        this.statusMessage = null;
        this.notice =
          error.code === PERMISSION_DENIED
            ? NOTICES.denied
            : NOTICES.unavailable;
      },
      { timeout: 10000, maximumAge: 60000 },
    );
  }

  @action
  closeNotice() {
    this.notice = null;
  }

  showPosition(position) {
    this.map.setCenter(position);
    this.map.setZoom(14);
    if (this.currentPositionMarker) {
      this.currentPositionMarker.position = position;
    } else {
      this.currentPositionMarker = new google.maps.marker.AdvancedMarkerElement(
        { map: this.map, position },
      );
    }
    // On phones the map sits below the search box.
    this.mapElement.scrollIntoView({ block: 'nearest' });
  }

  get isNotReady() {
    return !this.isReady;
  }

  get isShowingDeaneries() {
    return !this.boundaries;
  }

  get typesSelected() {
    let types = [];
    if (this.isParishesChecked) types.push('parish');
    if (this.isSchoolsChecked) types.push('school');
    if (this.isOfficesChecked) types.push('office');
    return types;
  }

  // Waits for the map to settle before searching the new area.
  boundsChanged = task({ restartable: true }, async () => {
    await timeout(1000);
    this.calcDistance();
  });

  fetchLocations = task({ restartable: true }, async () => {
    const types = this.typesSelected;
    if (types.length === 0) {
      this.mapMessage = null;
      return;
    }
    this.mapMessage = 'Loading…';
    const center = this.map.getCenter();
    let records;
    try {
      records = await this.store.query('location', {
        types,
        lat: center.lat(),
        lng: center.lng(),
        distance: this.currentDistance,
      });
    } catch {
      this.mapMessage =
        'We couldn’t load the churches, schools and offices. Move the map to try again.';
      return;
    }

    const newLocations = records.filter(
      (loc) => !this.locations.find((l) => l.id === loc.id),
    );
    newLocations.forEach((location) => this.createMarker(location));
    this.locations = this.locations.concat(newLocations);
    this.mapMessage = null;
  });

  calcDistance() {
    // https://stackoverflow.com/questions/3525670/radius-of-viewable-region-in-google-maps-v3
    const bounds = this.map.getBounds();
    const center = bounds.getCenter();
    const ne = bounds.getNorthEast();
    const r = 3963.0;
    const lat1 = center.lat() / 57.2958;
    const lon1 = center.lng() / 57.2958;
    const lat2 = ne.lat() / 57.2958;
    const lon2 = ne.lng() / 57.2958;
    this.currentDistance =
      r *
      Math.acos(
        Math.sin(lat1) * Math.sin(lat2) +
          Math.cos(lat1) * Math.cos(lat2) * Math.cos(lon2 - lon1),
      );
    this.fetchLocations.perform();
  }

  @action
  showParishes() {
    this.boundaries = true;
    this.deaneriesLayer?.setMap(null);
    this.parishBoundariesLayer?.setMap(this.map);
  }

  @action
  showDeaneries() {
    this.boundaries = false;
    this.parishBoundariesLayer?.setMap(null);
    this.deaneriesLayer?.setMap(this.map);
  }

  @action
  addressChanged(e) {
    this.address = e.target.value;
  }

  @action
  search(e) {
    e.preventDefault();
    if (!this.address?.trim()) {
      this.statusMessage = 'Type an address, city or ZIP code first.';
      return;
    }
    this.notice = null;
    this.statusMessage = 'Searching…';
    this.geocoder.geocode(
      { address: `${this.address}, Louisiana` },
      (results, status) => {
        // Google answers a search it can't place with the whole state.
        const found =
          status === 'OK' &&
          !results[0].types?.includes('administrative_area_level_1');

        if (found) {
          this.showPosition(results[0].geometry.location);
          this.statusMessage = `Showing ${results[0].formatted_address}`;
        } else if (status === 'OK' || status === 'ZERO_RESULTS') {
          this.statusMessage =
            'We couldn’t find that address. Try adding a city or ZIP code.';
        } else {
          this.statusMessage =
            'The search isn’t working right now. Please try again in a moment.';
        }
      },
    );
  }

  @action
  parishesSelected() {
    this.isParishesChecked = !this.isParishesChecked;
    this.updateMarkerVisibility('Parish', this.isParishesChecked);
    if (this.isParishesChecked) this.fetchLocations.perform();
  }

  @action
  officesSelected() {
    this.isOfficesChecked = !this.isOfficesChecked;
    this.updateMarkerVisibility('Office', this.isOfficesChecked);
    if (this.isOfficesChecked) this.fetchLocations.perform();
  }

  @action
  schoolsSelected() {
    this.isSchoolsChecked = !this.isSchoolsChecked;
    this.updateMarkerVisibility('School', this.isSchoolsChecked);
    if (this.isSchoolsChecked) this.fetchLocations.perform();
  }
}

// Within 150 km of the middle of the archdiocese, which reaches Grand Isle,
// Bogalusa and the mouth of the river.
function isNearby({ lat, lng }) {
  const radians = (degrees) => (degrees * Math.PI) / 180;
  const [lat1, lng1] = [radians(30.193627), radians(-90.165482)];
  const [lat2, lng2] = [radians(lat), radians(lng)];
  const kilometers =
    6371 *
    Math.acos(
      Math.sin(lat1) * Math.sin(lat2) +
        Math.cos(lat1) * Math.cos(lat2) * Math.cos(lng2 - lng1),
    );
  return kilometers < 150;
}
