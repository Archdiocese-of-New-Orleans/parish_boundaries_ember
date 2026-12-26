import EmberRouter from '@ember/routing/router';
import config from 'parish-boundaries-ember/config/environment';

export default class Router extends EmberRouter {
  location = config.locationType;
  rootURL = config.rootURL;
}

Router.map(function () {
  // A link to one parish. The map itself is in the application template.
  this.route('parish', { path: '/parish/:slug' });
});
