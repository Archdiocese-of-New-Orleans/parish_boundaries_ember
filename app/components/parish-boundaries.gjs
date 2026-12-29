import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { registerDestructor } from '@ember/destroyable';
import { task, timeout } from 'ember-concurrency';
import { modifier } from 'ember-modifier';
import ENV from '../config/environment';
import { t } from '../utils/language';
import { escapeHtml, safeUrl } from '../utils/escape-html';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import AddressSearch from './address-search';
import loadShapes from '../utils/load-shapes';
import {
  boundariesIn,
  boundaryOf,
  formatMiles,
  middleOf,
  nearestChurches,
} from '../utils/nearby';
import { boxAround, findBySlug, slugFor } from '../utils/parish-slug';
import { pinFor, positionDot } from '../utils/pins';
import {
  findBoundary,
  findChurch,
  infoUrl,
  parishInfoUrl,
  schoolFinderUrl,
} from '../utils/parish-finder';

// In front of the other pins, which Google stacks by their place on the screen.
const SELECTED_PIN_Z = 100000;

// Results that are one spot. A city or ZIP code can cover several parishes.
const EXACT_PLACES = [
  'street_address',
  'premise',
  'subpremise',
  'intersection',
  'establishment',
  'point_of_interest',
];

const NAVY = '#43498e';
// The red in the archdiocese's crest. Navy lines look like Google's highways.
const RED = '#a3262a';

const PERMISSION_DENIED = 1;

// How a parish came to be showing, which decides how its card introduces it.
const CLICKED = { kind: 'clicked' };
const VISITOR = { kind: 'visitor' };

// A city can cover dozens of parishes; a street address is the way to narrow it.
const AREA_LIMIT = 8;

// Pins closer than this many pixels are grouped. They are 45 pixels wide.
const GROUP_RADIUS = 60;
// Groups smaller than this many degrees (about 100 m) open as a list, because
// zooming in can't separate places that share an address.
const SAME_PLACE = 0.001;

// Matches the width in app.css where the parish card sits over the map.
const PHONE = '(max-width: 767px)';

// What to say when the visitor's location can't be used.
function noticeFor(kind) {
  return {
    title: t(`${kind}Title`),
    text: t(`${kind}Text`),
    help: kind === 'denied' ? t('deniedHelp') : null,
  };
}

// Churches or parishes to choose from. One with a shape opens its card; a
// church without one links to its page. Pointing at one with a shape, or
// reaching it with the keyboard, tells `@onPoint` so the map can show which.
const PlaceList = <template>
  <ul class="nearby-list">
    {{#each @items as |item|}}
      <li>
        {{#if item.boundary}}
          <button
            type="button"
            {{on "click" (fn @onPick item)}}
            {{on "mouseenter" (fn @onPoint item)}}
            {{on "mouseleave" (fn @onPoint null)}}
            {{on "focus" (fn @onPoint item)}}
            {{on "blur" (fn @onPoint null)}}
          >
            <span>{{item.name}}</span>
            {{#if item.distance}}
              <span class="nearby-distance">{{item.distance}}</span>
            {{/if}}
          </button>
        {{else}}
          <a href={{item.url}} target="_blank" rel="noopener noreferrer">
            <span>{{item.name}}</span>
            <span class="nearby-distance">{{item.distance}}</span>
          </a>
        {{/if}}
      </li>
    {{/each}}
  </ul>
</template>;

export default class ParishBoundariesComponent extends Component {
  <template>
    <div class="finder">
      <section class="finder-panel">
        <h1>{{t "heading"}}</h1>

        <AddressSearch
          @disabled={{this.isNotReady}}
          @onSearch={{this.search}}
          @onPick={{this.showPlace}}
        />

        <div class="tools">
          <button
            type="button"
            class="secondary"
            disabled={{this.isNotReady}}
            {{on "click" this.locate}}
          >
            {{t "useMyLocation"}}
          </button>
          {{! Mostly for staff, so it stays out of the way of finding a parish. }}
          <button
            type="button"
            class="secondary layers-button"
            aria-expanded={{if this.isLayersOpen "true" "false"}}
            aria-controls="layers"
            {{on "click" this.toggleLayers}}
          >
            {{t "mapLayers"}}
          </button>
          <div id="layers" class="layers-body" hidden={{this.isLayersClosed}}>
            <fieldset class="switch">
              <legend>{{t "boundaries"}}</legend>
              <div class="switch-options">
                <input
                  type="radio"
                  id="show-parishes"
                  name="boundaries"
                  checked={{this.boundaries}}
                  {{on "change" this.showParishes}}
                />
                <label for="show-parishes">{{t "parishes"}}</label>
                <input
                  type="radio"
                  id="show-deaneries"
                  name="boundaries"
                  checked={{this.isShowingDeaneries}}
                  {{on "change" this.showDeaneries}}
                />
                <label for="show-deaneries">{{t "deaneries"}}</label>
              </div>
            </fieldset>

            <fieldset class="checks">
              <legend>{{t "showOnMap"}}</legend>
              <label for="parishes">
                <input
                  type="checkbox"
                  id="parishes"
                  checked={{this.isParishesChecked}}
                  {{on "change" this.parishesSelected}}
                />
                {{t "churches"}}
              </label>
              <label for="schools">
                <input
                  type="checkbox"
                  id="schools"
                  checked={{this.isSchoolsChecked}}
                  {{on "change" this.schoolsSelected}}
                />
                {{t "schools"}}
              </label>
              <label for="offices">
                <input
                  type="checkbox"
                  id="offices"
                  checked={{this.isOfficesChecked}}
                  {{on "change" this.officesSelected}}
                />
                {{t "offices"}}
              </label>
            </fieldset>
          </div>
        </div>
        <p class="hint">{{t "locationHint"}}</p>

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
                aria-label={{t "closeMessage"}}
                {{on "click" this.closeNotice}}
              >
                ×
              </button>
            </div>
          {{/if}}
        </div>

        {{#if this.selected}}
          <section class="parish-card" aria-label={{t "parishDetails"}}>
            <p class="parish-card-intro">{{this.intro}}</p>
            <h2>{{this.selected.boundary.properties.name}}</h2>
            {{#if this.isWelcomed}}
              <p class="parish-card-welcome">{{t "welcome"}}</p>
            {{/if}}
            {{#if this.church}}
              <div {{this.cardPhoto this.church}}></div>
            {{/if}}
            <a
              class="parish-card-main"
              href={{this.parishInfoUrl}}
              target="_blank"
              rel="noopener noreferrer"
            >{{t "massTimes"}}</a>
            <p class="parish-card-links">
              {{#if this.church.phone}}
                <a href={{this.phoneUrl}}>{{this.callText}}</a>
              {{/if}}
              {{#if this.church}}
                <a
                  href={{this.directionsUrl}}
                  target="_blank"
                  rel="noopener noreferrer"
                >{{t "directions"}}</a>
                {{#if this.church.website}}
                  <a
                    href={{this.church.website}}
                    target="_blank"
                    rel="noopener noreferrer"
                  >{{t "parishWebsite"}}</a>
                {{/if}}
              {{/if}}
              <button type="button" class="share" {{on "click" this.share}}>
                {{t "share"}}
              </button>
              <span
                class="share-note"
                aria-live="polite"
              >{{this.shareNote}}</span>
            </p>
            {{#if this.church}}
              <p>
                {{this.church.name}}<br />
                {{this.church.address}}<br />
                {{#if this.church.address_2}}
                  {{this.church.address_2}}<br />
                {{/if}}
                {{this.church.city}},
                {{this.church.state}}
                {{this.church.zip}}
              </p>
            {{/if}}
            <button
              type="button"
              class="notice-close"
              aria-label={{t "closeParishDetails"}}
              {{on "click" this.clearSelection}}
            >
              ×
            </button>
            {{#if this.alsoNearby.length}}
              <h3>{{t "alsoNearby"}}</h3>
              <PlaceList
                @items={{this.alsoNearby}}
                @onPick={{this.pickNearby}}
                @onPoint={{this.pointAt}}
              />
            {{/if}}
          </section>
        {{/if}}

        {{#if this.listItems.length}}
          <section
            class="parish-card nearby-card"
            aria-label={{this.list.title}}
          >
            <h2>{{this.list.title}}</h2>
            <button
              type="button"
              class="notice-close"
              aria-label={{t "closeList"}}
              {{on "click" this.clearSelection}}
            >
              ×
            </button>
            <PlaceList
              @items={{this.listItems}}
              @onPick={{this.pickNearby}}
              @onPoint={{this.pointAt}}
            />
            {{#if this.listMore}}
              <p>{{this.andMore}}</p>
            {{/if}}
          </section>
        {{/if}}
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
  @service parishLink;

  map = null;
  mapElement = null;
  geocoder = null;
  infoWindow = null;
  pinGroups = null;
  deaneriesLayer = null;
  parishBoundariesLayer = null;
  markers = new Map();
  currentPositionMarker = null;
  currentDistance = null;
  boundariesLoaded = null;
  deansLoaded = null;
  features = [];
  pointed = null;
  highlightedPin = null;
  pickedDeanery = null;

  @tracked isReady = false;
  @tracked statusMessage = null;
  @tracked mapMessage = null;
  @tracked notice = null;
  @tracked boundaries = true;
  @tracked selected = null;
  // What to offer when there is no single parish to show: the churches nearest
  // a `position`, or the parishes in a `box`.
  @tracked list = null;
  @tracked isLayersOpen = false;
  @tracked shareNote = null;
  @tracked churches = [];
  @tracked isParishesChecked = true;
  @tracked isSchoolsChecked = false;
  @tracked isOfficesChecked = false;

  locations = [];

  mapModifier = modifier((element) => {
    this.setupMap(element);
  });

  cardPhoto = modifier((element, [church]) => {
    this.addPhoto(element, church);
    this.uncoverMarker(element.closest('.parish-card'));
    return () => element.replaceChildren();
  });

  // On phones the card is over the bottom of the map. Moves the map so the card
  // doesn’t hide the marker for the visitor or for the address searched.
  uncoverMarker(card) {
    if (!this.selected.position || !window.matchMedia(PHONE).matches) return;

    const map = this.mapElement.getBoundingClientRect();
    const markerY = map.top + map.height / 2;
    // Worked out from its height, because the card is still sliding in.
    const cardTop =
      window.innerHeight -
      (parseFloat(getComputedStyle(card).bottom) || 0) -
      card.offsetHeight;
    if (markerY < cardTop) return;

    this.map.setCenter(this.currentPositionMarker.position);
    this.map.panBy(0, markerY - (Math.max(map.top, 0) + cardTop) / 2);
  }

  async setupMap(element) {
    try {
      await this.googleMaps.load();
    } catch {
      this.mapMessage = t('mapFailed');
      return;
    }
    this.mapElement = element;

    this.map = new google.maps.Map(element, {
      mapId: ENV.GOOGLE_MAP_ID,
      center: { lat: 29.987571, lng: -90.210292 },
      zoom: 12,
      clickableIcons: false,
      // On phones a popup is nearly as wide as the map, and its name would
      // open under these buttons at the top.
      mapTypeControlOptions: window.matchMedia(PHONE).matches
        ? { position: google.maps.ControlPosition.LEFT_BOTTOM }
        : undefined,
    });

    this.geocoder = new google.maps.Geocoder();
    this.infoWindow = new google.maps.InfoWindow();
    this.infoWindow.addListener('closeclick', () => this.pickDeanery(null));
    this.pinGroups = this.googleMaps.groupPins({
      map: this.map,
      algorithmOptions: { radius: GROUP_RADIUS, maxZoom: 22 },
      renderer: { render: createGroupMarker },
      onClusterClick: (event, group) =>
        this.whenPinClicked(() => this.openGroup(group)),
    });

    this.map.addListener('bounds_changed', () => this.boundsChanged.perform());

    this.setupDataLayers();
    this.isReady = true;

    registerDestructor(
      this,
      this.parishLink.onChange((slug) => this.followLink(slug)),
    );
    // A link to a parish shows that parish, wherever the visitor is.
    const { slug } = this.parishLink;
    if (slug) this.boundariesLoaded.then(() => this.followLink(slug));
    else this.checkLocationPermission();
  }

  setupDataLayers() {
    this.parishBoundariesLayer = new google.maps.Data({ map: this.map });
    this.boundariesLoaded = this.loadBoundaries();
    this.styleLayer(this.parishBoundariesLayer);
    this.parishBoundariesLayer.addListener('click', (event) => {
      if (this._markerClicked) return;
      this.infoWindow.close();
      this.pickDeanery(null);
      this.select(this.features[event.feature.getId()], CLICKED);
    });

    this.deaneriesLayer = new google.maps.Data({ map: null });
    this.loadDeaneries();
    this.styleLayer(this.deaneriesLayer);
    this.deansLoaded = this.loadDeans();
    this.deaneriesLayer.addListener('click', (event) => {
      if (this._markerClicked) return;
      const name = event.feature.getProperty('name');
      this.pickDeanery(name);
      this.infoWindow.setContent(this.deaneryDetails(name));
      this.infoWindow.setPosition(event.latLng);
      this.infoWindow.open(this.map);
    });
  }

  async loadDeans() {
    try {
      return Array.from(await this.store.query('dean', {}));
    } catch {
      return []; // The deaneries are still useful without their deans.
    }
  }

  // Opens with the name, then adds the dean once they have loaded.
  deaneryDetails(name) {
    const details = document.createElement('div');
    const title = document.createElement('strong');
    title.textContent = name;
    details.append(title);

    const numeral = name.match(/^Deanery ([IVX]+)\b/)?.[1];
    this.deansLoaded.then((deans) => {
      const dean = deans.find((dean) => dean.numeral === numeral);
      if (dean?.deanName) addLine(details, t('dean', { name: dean.deanName }));
      if (dean?.deanPhone) addLine(details, dean.deanPhone);
    });
    return details;
  }

  async loadBoundaries() {
    try {
      const geoJson = await loadShapes('parishes');
      geoJson.features.forEach((feature, index) => (feature.id = index));
      this.parishBoundariesLayer.addGeoJson(geoJson);
      this.features = geoJson.features;
    } catch {
      this.mapMessage = t('boundariesFailed');
    }
  }

  async loadDeaneries() {
    try {
      this.deaneriesLayer.addGeoJson(await loadShapes('deaneries'));
    } catch {
      // The parishes, which show first, are still useful.
    }
  }

  // Tints the deanery whose popup is open, and clears it with `null`. By name,
  // because the backup copy of the deaneries gives them no ids.
  pickDeanery(name) {
    if (name === this.pickedDeanery) return;
    this.pickedDeanery = name;
    this.styleLayer(this.deaneriesLayer);
  }

  // The same quiet look for every shape, so the selected parish stands out,
  // or the deanery whose popup is open.
  // The parishes listed for a city or ZIP code get a lighter tint, and the one
  // being pointed at in a list a stronger one.
  styleLayer(layer) {
    const isParishes = layer === this.parishBoundariesLayer;
    const listed = new Set(
      isParishes && this.list?.box
        ? this.listItems.map(({ boundary }) => boundary.id)
        : [],
    );
    layer.setStyle((feature) => {
      const id = feature.getId();
      const isSelected = isParishes
        ? this.selected?.boundary.id === id
        : this.pickedDeanery === feature.getProperty('name');
      const isPointed = isParishes && this.pointed?.id === id && !isSelected;
      const isListed = listed.has(id);
      const isOutlined = isSelected || isPointed || isListed;
      return {
        fillColor: NAVY,
        fillOpacity: isSelected
          ? 0.35
          : isPointed
            ? 0.28
            : isListed
              ? 0.16
              : 0.06,
        strokeColor: isOutlined ? NAVY : RED,
        strokeOpacity: 0.9,
        strokeWeight: isSelected || isPointed ? 3.5 : isListed ? 2.75 : 2.25,
        zIndex: isSelected ? 3 : isPointed ? 2 : isListed ? 1 : 0,
      };
    });
  }

  // The shape of the list item under the pointer or the keyboard, if any.
  @action
  pointAt(item) {
    const boundary = item?.boundary ?? null;
    if (boundary === this.pointed) return;
    this.pointed = boundary;
    this.styleLayer(this.parishBoundariesLayer);
  }

  // Shows the parish in the web address, when it is not the one showing.
  followLink(slug) {
    const boundary = slug ? findBySlug(this.features, slug) : null;
    if (!boundary) {
      this.clearSelection();
      return;
    }
    // Going by the shape, because an old link can name it differently.
    if (boundary === this.selected?.boundary) return;

    this.select(boundary, CLICKED);
    this.map.fitBounds(boxAround(boundary), this.roomForCard());
  }

  // On phones the card is over the bottom of the map, up to half the screen.
  // The space to leave there, so a parish that is fitted on the map is not
  // behind it.
  roomForCard() {
    if (!window.matchMedia(PHONE).matches) return undefined;

    const map = this.mapElement.getBoundingClientRect();
    const covered = map.bottom - window.innerHeight / 2;
    // Never so much that there is no map left to fit the parish in.
    return { bottom: Math.max(0, Math.min(covered, map.height - 120)) };
  }

  @action
  async share() {
    const { name } = this.selected.boundary.properties;
    const url = this.parishLink.urlFor(slugFor(this.selected.boundary));
    if (navigator.share) {
      try {
        await navigator.share({ title: name, url });
      } catch {
        // They closed the share sheet.
      }
      return;
    }
    try {
      await navigator.clipboard.writeText(url);
      this.shareNote = t('linkCopied');
    } catch {
      this.shareNote = url;
    }
  }

  // `position` is where the visitor or their address is, when that is known.
  select(boundary, how, position = null) {
    this.selected = { boundary, how, position };
    this.list = null;
    this.pointed = null;
    this.shareNote = null;
    this.parishLink.show(slugFor(boundary));
    this.styleLayer(this.parishBoundariesLayer);
    this.highlightPin();
    this.loadChurches.perform();
  }

  @action
  clearSelection() {
    this.selected = null;
    this.list = null;
    this.pointed = null;
    this.parishLink.show(null);
    this.styleLayer(this.parishBoundariesLayer);
    this.highlightPin();
  }

  // Selects the parish at a position. Returns whether there is one.
  async selectAt(position, how) {
    this.clearSelection();
    this._latestPosition = position;
    await this.boundariesLoaded;
    // A newer search may have finished while the boundaries were loading.
    if (this._latestPosition !== position) return true;

    const boundary = findBoundary(this.features, position);
    if (boundary) {
      this.select(boundary, how, position);
    } else {
      this.list = { title: t('nearestChurches'), position };
      this.loadChurches.perform();
    }
    return Boolean(boundary);
  }

  // The parishes that reach into a city or ZIP code, tinted on the map. When
  // there is only one, the whole area is in it, so that parish is the answer.
  async showArea(viewport, address) {
    const box = viewport?.toJSON?.() ?? viewport;
    this._latestPosition = box;
    if (!box) return;

    this.map.fitBounds(box);
    await this.boundariesLoaded;
    if (this._latestPosition !== box) return;

    const boundaries = boundariesIn(this.features, box);
    if (boundaries.length === 1) {
      this.statusMessage = null;
      this.select(boundaries[0], { kind: 'address', address });
      return;
    }
    this.list = { title: t('parishesInArea'), box };
    this.styleLayer(this.parishBoundariesLayer);
  }

  churchItems(position, count, except) {
    return nearestChurches(this.churches, position, count, except).map(
      ({ church, miles }) => {
        const boundary = boundaryOf(this.features, church);
        return {
          name: church.name,
          distance: formatMiles(miles, t('miles')),
          church,
          // A church inside the parish already showing has nothing new to open.
          boundary: boundary === this.selected?.boundary ? null : boundary,
          url: infoUrl(church),
        };
      },
    );
  }

  get alsoNearby() {
    const { position } = this.selected;
    return position ? this.churchItems(position, 2, this.church) : [];
  }

  get areaBoundaries() {
    return this.list?.box ? boundariesIn(this.features, this.list.box) : [];
  }

  get listItems() {
    if (!this.list) return [];
    if (this.list.position) return this.churchItems(this.list.position, 3);
    return this.areaBoundaries
      .slice(0, AREA_LIMIT)
      .map((boundary) => ({ name: boundary.properties.name, boundary }));
  }

  get listMore() {
    return Math.max(this.areaBoundaries.length - AREA_LIMIT, 0);
  }

  @action
  pickNearby({ boundary, church }) {
    this.infoWindow.close();
    this.pickDeanery(null);
    this.select(boundary, CLICKED);
    this.map.panTo(
      church ? { lat: church.lat, lng: church.lng } : middleOf(boundary),
    );
  }

  // Every church, because a parish's own can be outside the visible map.
  loadChurches = task({ drop: true }, async () => {
    if (this.churches.length > 0) return;
    try {
      const records = await this.store.query('location', {
        types: ['parish'],
        lat: 30.1,
        lng: -90.1,
        distance: 150,
      });
      this.churches = records.filter(({ type }) => type === 'Parish');
      this.highlightPin();
    } catch {
      // The card is still useful without the address.
    }
  });

  // Makes the selected parish's church the pin that stands out. It also stays
  // out of the numbered groups, which would hide it behind a count.
  highlightPin() {
    const church = this.selected && this.church;
    const pin = (church && this.markers.get(church.id)) ?? null;
    const old = this.highlightedPin;
    if (pin === old) return;

    if (old) {
      old.content.classList.remove('pin-selected');
      old.zIndex = null;
      old.map = null;
      if (this.isParishesChecked) this.pinGroups.addMarkers([old]);
    }
    if (pin) {
      pin.content.classList.add('pin-selected');
      pin.zIndex = SELECTED_PIN_Z;
      this.pinGroups.removeMarkers([pin]);
      pin.map = this.isParishesChecked ? this.map : null;
    }
    this.highlightedPin = pin;
  }

  get church() {
    return findChurch(this.selected.boundary, this.churches);
  }

  // Someone who looked up where they live, not someone exploring the map.
  get isWelcomed() {
    return this.selected.how !== CLICKED;
  }

  get intro() {
    const { kind, address } = this.selected.how;
    if (kind === 'address') return t('introAddress', { address });
    return t(kind === 'visitor' ? 'introVisitor' : 'introClicked');
  }

  get callText() {
    return t('call', { phone: this.church.phone });
  }

  get andMore() {
    return t('andMore', { count: this.listMore });
  }

  get phoneUrl() {
    return `tel:+1${this.church.phone.replace(/\D/g, '')}`;
  }

  get directionsUrl() {
    const { address, city, state, zip } = this.church;
    const destination = `${address}, ${city}, ${state} ${zip}`;
    return `https://www.google.com/maps/dir/?api=1&destination=${encodeURIComponent(destination)}`;
  }

  get parishInfoUrl() {
    const name = this.church?.name ?? this.selected.boundary.properties.name;
    return parishInfoUrl(name, this.church);
  }

  createMarker(location) {
    const marker = new google.maps.marker.AdvancedMarkerElement({
      position: { lat: location.lat, lng: location.lng },
      content: pinFor(location),
      title: location.name,
    });

    marker.addListener('gmp-click', () => {
      this.whenPinClicked(() => {
        // On phones the parish card would cover the popup.
        if (window.matchMedia(PHONE).matches) this.clearSelection();
        const content = document.createElement('div');
        content.className = 'pin-details';
        content.innerHTML = `
          <h2>${nameLink(location)}</h2>
          <p>${escapeHtml(location.address)}${location.address_2 ? '<br>' + escapeHtml(location.address_2) : ''}<br>
          <span>${escapeHtml(location.city)}, ${escapeHtml(location.state)} ${escapeHtml(location.zip)}</span></p>
          ${linksHtml(location)}
        `;
        this.addPhoto(content, location);
        this.pickDeanery(null);
        this.infoWindow.setContent(content);
        this.infoWindow.open(this.map, marker);
      });
    });

    this.markers.set(location.id, marker);
  }

  // Adds a location's photo to a popup or the parish card. Takes up its space
  // before it loads, because Google only fits a popup on the map when it opens.
  async addPhoto(content, location) {
    if (!this.googleMaps.hasPhoto(location)) return;

    const link = document.createElement('a');
    link.className = 'pin-photo';
    link.target = '_blank';
    link.rel = 'noopener noreferrer';

    const image = document.createElement('img');
    image.alt = '';
    // For example, when the daily limit on photos is reached.
    image.addEventListener('error', () => link.remove());

    link.append(image, t('streetView'));
    content.append(link);

    const photo = await this.googleMaps.findPhoto(location);
    if (photo) {
      image.src = photo.src;
      link.href = photo.link;
    } else {
      link.remove();
    }
  }

  // A click on a pin also reaches the shape under it, which must ignore it.
  whenPinClicked(callback) {
    this._markerClicked = true;
    callback();
    setTimeout(() => {
      this._markerClicked = false;
    }, 0);
  }

  openGroup({ bounds, marker, markers }) {
    const { lat, lng } = bounds.toSpan().toJSON();
    if (Math.max(lat, lng) > SAME_PLACE) {
      this.infoWindow.close();
      this.pickDeanery(null);
      this.map.fitBounds(bounds);
      return;
    }
    const names = this.locations
      .filter(({ id }) => markers.includes(this.markers.get(id)))
      .map((location) => `<li>${nameLink(location)}</li>`)
      .sort();
    this.pickDeanery(null);
    this.infoWindow.setContent(
      `<h2>${t('placesHere', { count: names.length })}</h2><ul class="pin-list">${names.join('')}</ul>`,
    );
    this.infoWindow.open(this.map, marker);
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
    const markers = this.locations
      .filter((location) => location.type === type)
      .map(({ id }) => this.markers.get(id))
      .filter((marker) => marker !== this.highlightedPin);
    if (visible) this.pinGroups.addMarkers(markers);
    else this.pinGroups.removeMarkers(markers);
    if (type === 'Parish' && this.highlightedPin) {
      this.highlightedPin.map = visible ? this.map : null;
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
    if (permission.state === 'denied') this.notice = noticeFor('denied');
  }

  @action
  locate() {
    this.notice = null;
    if (!navigator.geolocation) {
      this.notice = noticeFor('unavailable');
      return;
    }
    this.statusMessage = t('findingLocation');
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        this.statusMessage = null;
        const position = { lat: coords.latitude, lng: coords.longitude };
        if (isNearby(position)) {
          this.showPosition(position, t('yourLocation'));
          this.showParishAtVisitor(position);
        } else {
          this.notice = noticeFor('outside');
        }
      },
      (error) => {
        this.statusMessage = null;
        this.notice =
          error.code === PERMISSION_DENIED
            ? noticeFor('denied')
            : noticeFor('unavailable');
      },
      { timeout: 10000, maximumAge: 60000 },
    );
  }

  async showParishAtVisitor(position) {
    if (!(await this.selectAt(position, VISITOR))) {
      this.statusMessage = t('visitorOutside');
    }
  }

  async showParishForAddress({ location, formattedAddress, types, viewport }) {
    const address = formattedAddress.replace(/, (USA|EE\. UU\.|Hoa Kỳ)$/, '');

    if (!types.some((type) => EXACT_PLACES.includes(type))) {
      this.clearSelection();
      this.statusMessage = t('areaOnly', { address });
      this.showArea(viewport, address);
      return;
    }
    this.statusMessage = null;
    const position = { lat: location.lat(), lng: location.lng() };
    if (!(await this.selectAt(position, { kind: 'address', address }))) {
      this.statusMessage = t('addressOutside', { address });
    }
  }

  @action
  closeNotice() {
    this.notice = null;
  }

  showPosition(position, title) {
    this.map.setCenter(position);
    this.map.setZoom(14);
    if (this.currentPositionMarker) {
      this.currentPositionMarker.position = position;
      this.currentPositionMarker.title = title;
    } else {
      this.currentPositionMarker = new google.maps.marker.AdvancedMarkerElement(
        // Behind the church pins, so they can still be clicked. Google gives
        // those a zIndex from their place on the screen, which can be negative.
        {
          map: this.map,
          position,
          title,
          content: positionDot(),
          zIndex: -100000,
        },
      );
    }
  }

  get isLayersClosed() {
    return !this.isLayersOpen;
  }

  @action
  toggleLayers() {
    this.isLayersOpen = !this.isLayersOpen;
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
    this.mapMessage = t('loading');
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
      this.mapMessage = t('locationsFailed');
      return;
    }

    const newLocations = records.filter(
      (loc) => !this.locations.find((l) => l.id === loc.id),
    );
    newLocations.forEach((location) => this.createMarker(location));
    this.locations = this.locations.concat(newLocations);
    this.pinGroups.addMarkers(
      newLocations
        .filter((location) => this.markerShouldShow(location))
        .map(({ id }) => this.markers.get(id)),
    );
    this.highlightPin();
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
    this.infoWindow.close();
    this.pickDeanery(null);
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
  showPlace(place) {
    this.notice = null;
    this.showPosition(place.location, t('searchedPlace'));
    this.showParishForAddress(place);
  }

  @action
  search(address) {
    if (!address.trim()) {
      this.statusMessage = t('typeFirst');
      return;
    }
    this.notice = null;
    this.statusMessage = t('searching');
    this.geocoder.geocode(
      { address: `${address}, Louisiana` },
      (results, status) => {
        // Google answers a search it can't place with the whole state.
        const found =
          status === 'OK' &&
          !results[0].types?.includes('administrative_area_level_1');

        if (found) {
          const [{ geometry, formatted_address, types }] = results;
          this.showPlace({
            location: geometry.location,
            formattedAddress: formatted_address,
            types,
            viewport: geometry.viewport,
          });
        } else if (status === 'OK' || status === 'ZERO_RESULTS') {
          this.statusMessage = t('notFound');
        } else {
          this.statusMessage = t('searchDown');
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

function createGroupMarker({ count, position }) {
  const content = document.createElement('div');
  content.className = 'pin-group';
  content.textContent = count;
  return new google.maps.marker.AdvancedMarkerElement({
    position,
    content,
    title: t('groupTitle', { count }),
    zIndex: 1,
  });
}

function nameLink(location) {
  return `<a href="${safeUrl(infoUrl(location))}" target="_blank" rel="noopener noreferrer">${escapeHtml(location.name)}</a>`;
}

function linksHtml(location) {
  if (location.type === 'Parish') return '';

  const links = [
    [
      t(location.type === 'School' ? 'schoolWebsite' : 'officeWebsite'),
      location.website,
    ],
    [
      t('schoolFinder'),
      location.type === 'School' && schoolFinderUrl(location),
    ],
  ]
    .map(([text, url]) => [escapeHtml(text), safeUrl(url || '')])
    .filter(([, url]) => url)
    .map(
      ([text, url]) =>
        `<a href="${url}" target="_blank" rel="noopener noreferrer">${text}</a>`,
    );
  return links.length ? `<p class="pin-links">${links.join('')}</p>` : '';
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

function addLine(parent, text) {
  const line = document.createElement('div');
  line.textContent = text;
  parent.append(line);
}
