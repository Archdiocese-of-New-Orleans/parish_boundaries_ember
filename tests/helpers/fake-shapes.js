import ENV from 'parish-boundaries-ember/config/environment';

// Answers for the API's shapes, so tests never reach it. Set `this.shapes` to
// give an answer; without one the API fails and the app uses its own copy.
export function setupFakeShapes(hooks) {
  hooks.beforeEach(function () {
    const root = `${ENV.host}/boundaries/`;
    this.shapes = {};
    this.shapeRequests = [];
    this.originalFetch = window.fetch;
    window.fetch = async (url, options) => {
      if (!String(url).startsWith(root)) {
        return this.originalFetch.call(window, url, options);
      }
      const kind = url.slice(root.length);
      this.shapeRequests.push(kind);
      const shapes = this.shapes[kind];
      return shapes
        ? new Response(JSON.stringify(shapes))
        : new Response('', { status: 500 });
    };
  });

  hooks.afterEach(function () {
    window.fetch = this.originalFetch;
  });
}
