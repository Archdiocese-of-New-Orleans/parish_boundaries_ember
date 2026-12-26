import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { concat, fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { task, timeout } from 'ember-concurrency';
import { language, t } from '../utils/language';

// Google charges for each lookup past a monthly allowance, so wait for enough
// letters to be useful and for a pause in the typing.
const MIN_LETTERS = 4;
const TYPING_PAUSE = 300;

// The archdiocese and a little around it.
const AREA = { south: 28.8, west: -91.2, north: 31.1, east: -88.7 };

/**
 * The address box, with suggestions while typing. Calls `@onPick` with the
 * place someone chose, or `@onSearch` with the text if they didn't choose one.
 */
export default class AddressSearch extends Component {
  <template>
    <form class="search" {{on "submit" this.submit}}>
      <label for="address">{{t "addressLabel"}}</label>
      <div class="search-row" {{on "focusout" this.focusMoved}}>
        <input
          id="address"
          type="text"
          placeholder={{t "addressPlaceholder"}}
          enterkeyhint="search"
          autocomplete="off"
          role="combobox"
          aria-autocomplete="list"
          aria-controls="address-suggestions"
          aria-expanded={{if this.isOpen "true" "false"}}
          aria-activedescendant={{this.activeId}}
          value={{this.text}}
          {{on "input" this.changed}}
          {{on "keydown" this.keyPressed}}
        />
        <button type="submit" class="primary" disabled={{@disabled}}>
          {{t "search"}}
        </button>
        <div class="suggestions" hidden={{this.isClosed}}>
          <ul
            id="address-suggestions"
            role="listbox"
            aria-label={{t "suggestions"}}
          >
            {{#each this.suggestions as |suggestion index|}}
              <li
                id={{concat "suggestion-" index}}
                role="option"
                aria-selected={{if (this.isActive index) "true" "false"}}
                tabindex="-1"
                {{on "click" (fn this.clicked suggestion)}}
              >
                <span class="suggestion-main">{{suggestion.mainText}}</span>
                {{suggestion.secondaryText}}
              </li>
            {{/each}}
          </ul>
          {{! Google requires its name beside the suggestions. }}
          <p translate="no">Google Maps</p>
        </div>
      </div>
    </form>
  </template>

  @service googleMaps;

  @tracked text = '';
  @tracked suggestions = [];
  @tracked activeIndex = -1;

  // Google bills one search's lookups together when they share a token.
  sessionToken = null;

  get isOpen() {
    return this.suggestions.length > 0;
  }

  get isClosed() {
    return !this.isOpen;
  }

  get activeId() {
    return this.activeIndex >= 0 ? `suggestion-${this.activeIndex}` : null;
  }

  isActive = (index) => index === this.activeIndex;

  suggest = task({ restartable: true }, async () => {
    await timeout(TYPING_PAUSE);
    try {
      const { AutocompleteSuggestion, AutocompleteSessionToken } =
        await this.googleMaps.loadPlaces();
      this.sessionToken ??= new AutocompleteSessionToken();
      const { suggestions } =
        await AutocompleteSuggestion.fetchAutocompleteSuggestions({
          input: this.text,
          sessionToken: this.sessionToken,
          locationRestriction: AREA,
          region: 'us',
          language: language(),
        });
      this.activeIndex = -1;
      this.suggestions = suggestions
        .filter(({ placePrediction }) => placePrediction)
        .map(({ placePrediction }) => ({
          placePrediction,
          mainText: placePrediction.mainText?.text ?? placePrediction.text.text,
          secondaryText: placePrediction.secondaryText?.text,
          text: placePrediction.text.text,
        }));
    } catch {
      // The Search button still works without suggestions.
      this.close();
    }
  });

  @action
  changed(event) {
    this.text = event.target.value;
    if (this.text.trim().length < MIN_LETTERS) this.close();
    else this.suggest.perform();
  }

  @action
  keyPressed(event) {
    if (!this.isOpen) return;
    const { length } = this.suggestions;
    switch (event.key) {
      case 'ArrowDown':
        this.activeIndex = (this.activeIndex + 1) % length;
        break;
      case 'ArrowUp':
        this.activeIndex =
          this.activeIndex <= 0 ? length - 1 : this.activeIndex - 1;
        break;
      case 'Escape':
        this.close();
        break;
      default:
        return;
    }
    event.preventDefault();
  }

  // Pressing a suggestion moves focus to it, which must not close the list
  // before the click lands.
  @action
  focusMoved({ currentTarget, relatedTarget }) {
    if (!currentTarget.contains(relatedTarget)) this.close();
  }

  @action
  close() {
    this.suggest.cancelAll();
    this.suggestions = [];
    this.activeIndex = -1;
  }

  @action
  submit(event) {
    event.preventDefault();
    const active = this.suggestions[this.activeIndex];
    if (active) {
      this.pick(active);
      return;
    }
    this.close();
    this.args.onSearch(this.text);
  }

  @action
  clicked(suggestion, { currentTarget }) {
    // Removing a focused element fires focusout while Ember is rendering.
    currentTarget.blur();
    this.pick(suggestion);
  }

  async pick({ placePrediction, text }) {
    this.text = text;
    this.close();
    // Looking up the place ends the session, so the next search needs a new one.
    this.sessionToken = null;
    const place = placePrediction.toPlace();
    try {
      await place.fetchFields({
        fields: ['location', 'formattedAddress', 'types', 'viewport'],
      });
    } catch {
      this.args.onSearch(text);
      return;
    }
    this.args.onPick(place);
  }
}
