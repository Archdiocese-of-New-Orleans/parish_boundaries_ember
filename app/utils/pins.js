// The pins on the map, drawn here so they stay sharp on every screen and take
// their colors from the stylesheet.

const SYMBOLS = {
  // A cross.
  Parish: '<path d="M14.5 6h3v5h5v3h-5v10h-3V14h-5v-3h5z"/>',
  // A graduation cap.
  School:
    '<path d="M16 7.5 26.5 12.5 16 17.5 5.5 12.5z"/>' +
    '<path d="M10 16.4v3.8c0 1.3 2.7 2.6 6 2.6s6-1.3 6-2.6v-3.8l-6 2.9z"/>',
  // A building with windows and a door.
  Office:
    '<path fill-rule="evenodd" d="M10 6.5h12v17H10zm2.5 2.5v2.5H15V9zm4.5 0v2.5h2.5V9zm-4.5 4.5V16H15v-2.5zm4.5 0V16h2.5v-2.5zm-2.5 5v5h3v-5z"/>',
};

// What a marker shows for a church, school or office.
export function pinFor(location) {
  const pin = document.createElement('div');
  pin.className = `pin pin-${location.type.toLowerCase()}`;
  pin.innerHTML = `
    <svg viewBox="0 0 32 42" width="29" height="38" aria-hidden="true">
      <path class="pin-shape" d="M16 41C16 41 2 25.5 2 15a14 14 0 1 1 28 0c0 10.5-14 26-14 26z"/>
      <g class="pin-symbol">${SYMBOLS[location.type] ?? ''}</g>
    </svg>`;
  return pin;
}

// Where the visitor is, or the place they searched for. A dot, so it can't be
// taken for a church.
export function positionDot() {
  const dot = document.createElement('div');
  dot.className = 'pin-here';
  return dot;
}
