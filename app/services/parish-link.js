import Service, { service } from '@ember/service';

// The parish in the web address, so that a parish can be linked to and shared.
// Never an address or a position: links get pasted and logged.
export default class ParishLinkService extends Service {
  @service router;

  // What was last asked for, which the address only catches up with later.
  _asked = undefined;

  get slug() {
    return this.router.currentRoute?.params?.slug ?? null;
  }

  // Shows a parish in the address, or none. A new parish adds a step to the
  // browser's history, so Back returns to the one before.
  show(slug) {
    const latest = this._asked === undefined ? this.slug : this._asked;
    if (slug === latest) return;

    this._asked = slug;
    if (slug) this.router.transitionTo('parish', slug);
    else this.router.replaceWith('index');
  }

  urlFor(slug) {
    return window.location.origin + this.router.urlFor('parish', slug);
  }

  // Calls back with the parish whenever the address changes, such as on Back.
  // Returns a function that stops it.
  onChange(callback) {
    const changed = () => {
      this._asked = this.slug;
      callback(this.slug);
    };
    this.router.on('routeDidChange', changed);
    return () => this.router.off('routeDidChange', changed);
  }
}
