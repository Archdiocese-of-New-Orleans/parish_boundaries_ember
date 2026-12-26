import Service from '@ember/service';
import { setOptions, importLibrary } from '@googlemaps/js-api-loader';
import { MarkerClusterer } from '@googlemaps/markerclusterer';
import config from '../config/environment';
import { language } from '../utils/language';

const STREET_VIEW_URL = 'https://maps.googleapis.com/maps/api/streetview';

export default class GoogleMapsService extends Service {
  _promise = null;

  load() {
    if (!this._promise) {
      setOptions({
        key: config.GOOGLE_MAPS_API_KEY,
        version: 'weekly',
        language: language(),
      });
      this._promise = Promise.all([
        importLibrary('maps'),
        importLibrary('marker'),
        importLibrary('geocoding'),
      ]);
    }
    return this._promise;
  }

  // Only needed once someone types an address.
  loadPlaces() {
    return importLibrary('places');
  }

  // Shows pins that would overlap as one numbered circle.
  groupPins(options) {
    return new MarkerClusterer(options);
  }

  hasPhoto({ streetView }) {
    return Boolean(streetView);
  }

  // The Street View photo of a location and a link to look around from there, or
  // null when Google can't provide it.
  async findPhoto({ streetView }) {
    const { lat, lng, heading, pitch, fov } = streetView;
    const key = config.GOOGLE_MAPS_API_KEY;
    try {
      // This lookup is free. Only loading the photo itself counts.
      const response = await fetch(
        `${STREET_VIEW_URL}/metadata?${new URLSearchParams({
          location: `${lat},${lng}`,
          radius: 50,
          source: 'outdoor',
          key,
        })}`,
      );
      const { status, pano_id: pano, location } = await response.json();
      if (status !== 'OK') return null;

      return {
        src: `${STREET_VIEW_URL}?${new URLSearchParams({ pano, heading, pitch, fov, size: '560x316', key })}`,
        link: `https://www.google.com/maps/@?${new URLSearchParams({
          api: 1,
          map_action: 'pano',
          pano,
          viewpoint: `${location.lat},${location.lng}`,
          heading,
          pitch,
          fov,
        })}`,
      };
    } catch {
      return null;
    }
  }
}
