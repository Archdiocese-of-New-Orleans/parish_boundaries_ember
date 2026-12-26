// Stands in for the Google Maps API so tests never load the real one. Every
// object the component creates is recorded so a test can inspect it.
export function setupFakeGoogleMaps(hooks) {
  hooks.beforeEach(function () {
    const created = {
      maps: [],
      layers: [],
      markers: [],
      groupPins: null,
      infoWindows: [],
      geocodeResponse: { results: [], status: 'ZERO_RESULTS' },
      geocodeRequests: [],
      suggestions: [],
      suggestionRequests: [],
      photo: null,
    };

    class Evented {
      listeners = {};
      addListener(name, callback) {
        this.listeners[name] = callback;
      }
      trigger(name, event) {
        return this.listeners[name](event);
      }
    }

    class FakeMap extends Evented {
      constructor(element, options) {
        super();
        this.center = options.center;
        this.zoom = options.zoom;
        this.options = options;
        created.maps.push(this);
      }
      setCenter(center) {
        this.center = center;
      }
      setZoom(zoom) {
        this.zoom = zoom;
      }
      panTo(position) {
        this.pannedTo = position;
      }
      panBy(x, y) {
        this.pannedBy = { x, y };
      }
      fitBounds(bounds, padding) {
        this.fittedTo = bounds;
        this.fitPadding = padding;
      }
      getCenter() {
        return latLng(this.center);
      }
      getBounds() {
        const { lat, lng } = this.center;
        return {
          getCenter: () => latLng(this.center),
          getNorthEast: () => latLng({ lat: lat + 0.1, lng: lng + 0.1 }),
        };
      }
    }

    class FakeData extends Evented {
      constructor({ map }) {
        super();
        this.map = map;
        created.layers.push(this);
      }
      addGeoJson(geoJson) {
        this.features = geoJson.features;
      }
      setStyle(style) {
        this.style = style;
      }
      setMap(map) {
        this.map = map;
      }
    }

    class FakeInfoWindow extends Evented {
      constructor() {
        super();
        created.infoWindows.push(this);
      }
      setContent(content) {
        this.content = content;
      }
      setPosition(position) {
        this.position = position;
      }
      close() {
        this.openedOn = null;
      }
      open(map, anchor) {
        this.openedOn = map;
        this.anchor = anchor;
      }
    }

    class FakeMarker extends Evented {
      constructor(options) {
        super();
        Object.assign(this, options);
        created.markers.push(this);
      }
    }

    class FakeGeocoder {
      geocode(request, callback) {
        created.geocodeRequests.push(request);
        const { results, status } = created.geocodeResponse;
        callback(results, status);
      }
    }

    this.originalGoogle = window.google;
    window.google = {
      maps: {
        Map: FakeMap,
        ControlPosition: { LEFT_BOTTOM: 'left bottom' },
        Data: FakeData,
        InfoWindow: FakeInfoWindow,
        Geocoder: FakeGeocoder,
        marker: { AdvancedMarkerElement: FakeMarker },
      },
    };
    const googleMaps = this.owner.lookup('service:google-maps');
    googleMaps.load = () => Promise.resolve();
    googleMaps.findPhoto = async () => created.photo;
    googleMaps.loadPlaces = async () => ({
      AutocompleteSessionToken: class {},
      AutocompleteSuggestion: {
        fetchAutocompleteSuggestions: async (request) => {
          created.suggestionRequests.push(request);
          if (created.suggestions instanceof Error) throw created.suggestions;
          return { suggestions: created.suggestions };
        },
      },
    });
    // Shows every pin on its own; a test can call the options to make a group.
    googleMaps.groupPins = (options) => {
      created.groupPins = options;
      // The pins it has been given, which are the ones it could group.
      created.grouped = new Set();
      return {
        addMarkers: (markers) =>
          markers.forEach((marker) => {
            marker.map = options.map;
            created.grouped.add(marker);
          }),
        removeMarkers: (markers) =>
          markers.forEach((marker) => {
            marker.map = null;
            created.grouped.delete(marker);
          }),
      };
    };
    this.google = created;

    // The browser's own location must not affect the tests.
    this.position = null;
    this.locationError = null;
    this.locationRequests = 0;
    this.locationPermission = 'prompt';
    Object.defineProperty(navigator, 'permissions', {
      configurable: true,
      value: { query: async () => ({ state: this.locationPermission }) },
    });
    Object.defineProperty(navigator, 'geolocation', {
      configurable: true,
      value: {
        getCurrentPosition: (success, failure) => {
          this.locationRequests++;
          if (this.position) success({ coords: this.position });
          if (this.locationError) failure({ code: this.locationError });
        },
      },
    });
  });

  hooks.afterEach(function () {
    window.google = this.originalGoogle;
    delete navigator.geolocation;
    delete navigator.permissions;
  });
}

export function fakeFeature(properties, id) {
  return { getProperty: (name) => properties[name], getId: () => id };
}

// A suggestion whose details are `place`, or fail to load without one.
export function fakeSuggestion(mainText, secondaryText, place) {
  return {
    placePrediction: {
      text: { text: `${mainText}, ${secondaryText}` },
      mainText: { text: mainText },
      secondaryText: { text: secondaryText },
      toPlace: () => ({
        ...place,
        fetchFields: async () => {
          if (!place) throw new Error('no details');
        },
      }),
    },
  };
}

export function fakeGroup(markers, span) {
  return {
    markers,
    marker: {},
    bounds: { toSpan: () => ({ toJSON: () => span }) },
  };
}

export function latLng({ lat, lng }) {
  return { lat: () => lat, lng: () => lng };
}
