// Churches whose Street View photo was checked by eye on December 23, 2026, keyed
// by location ID. The rest had no photo, or one of a neighbor’s house, a parking lot
// or trees, so their popups don’t show one.
//
// "from" is where Google looks for the photo: the map pin, the street address or
// the exact coordinates of a camera spot with a better view.
// "heading" is the compass direction the camera faces.
// "fov" is how wide the view is, in degrees. Smaller zooms in. It’s 90 by default.
export default {
  // All Saints
  146: { from: 'address', heading: 257 },
  // Blessed Francis Xavier Seelos
  147: { from: [29.96466, -90.04611], heading: 67, fov: 69 },
  // Center of Jesus The Lord
  148: { from: 'address', heading: 115 },
  // St. Edward The Confessor
  149: { from: [29.98362, -90.18696], heading: 325, fov: 78 },
  // Annunciation
  150: { from: 'pin', heading: 261 },
  // Ascension of Our Lord
  151: { from: [30.08371, -90.47931], heading: 261, fov: 84 },
  // Christ The King
  152: { from: 'address', heading: 6 },
  // Corpus Christi-epiphany
  153: { from: 'address', heading: 260 },
  // Holy Family - Franklinton
  154: { from: 'address', heading: 261 },
  // Holy Family - Luling
  155: { from: [29.90785, -90.35065], heading: 91, fov: 82 },
  // St. Katharine Drexel
  156: { from: [29.93209, -90.09337], heading: 72, fov: 58 },
  // Holy Name of Jesus
  158: { from: [29.93409, -90.12217], heading: 20, fov: 90 },
  // Holy Name of Mary
  159: { from: 'pin', heading: 169 },
  // Holy Spirit (Algiers)
  160: { from: 'address', heading: 136 },
  // Immaculate Conception - Marrero
  161: { from: 'address', heading: 317 },
  // Immaculate Conception - New Orleans
  162: { from: 'pin', heading: 227 },
  // Mary Queen of Peace
  164: { from: 'address', heading: 91 },
  // Mary Queen of Vietnam
  165: { from: [30.04023, -89.919], heading: 357, fov: 78 },
  // Most Holy Trinity
  167: { from: [30.41183, -90.07241], heading: 283, fov: 51 },
  // Our Lady of Divine Providence
  168: { from: [29.98741, -90.22646], heading: 343, fov: 84 },
  // Our Lady of Grace
  169: { from: [30.05044, -90.53158], heading: 38, fov: 45 },
  // Our Lady of Lourdes - Slidell
  170: { from: 'pin', heading: 116 },
  // Our Lady of Perpetual Help - Belle Chasse
  171: { from: 'pin', heading: 204 },
  // Our Lady of Perpetual Help - Kenner
  172: { from: [29.97541, -90.24743], heading: 73, fov: 69 },
  // Our Lady of Prompt Succor - Chalmette
  173: { from: 'address', heading: 294 },
  // Our Lady of Prompt Succor, Westwego – Holy Guardian Angels Mission, Bridge City
  174: { from: [29.90909, -90.14514], heading: 265, fov: 80 },
  // Our Lady of The Angels
  175: { from: [29.92523, -90.21882], heading: 260, fov: 35 },
  // Our Lady of The Holy Rosary
  176: { from: 'address', heading: 275 },
  // Our Lady of The Lake
  177: { from: 'address', heading: 299 },
  // Our Lady of The Rosary
  178: { from: 'pin', heading: 206 },
  // Resurrection of Our Lord
  180: { from: [30.02328, -89.97187], heading: 304, fov: 65 },
  // Sacred Heart
  181: { from: 'address', heading: 213 },
  // Sacred Heart of Jesus
  182: { from: 'pin', heading: 278 },
  // St. Agnes
  183: { from: 'address', heading: 185 },
  // St. Bernard
  184: { from: [29.86706, -89.81842], heading: 35, fov: 35 },
  // St. Genevieve
  185: { from: 'address', heading: 264 },
  // St. Margaret Mary
  187: { from: 'address', heading: 88 },
  // St. Agnes le Thi Thanh
  188: { from: [29.89135, -90.12346], heading: 189, fov: 38 },
  // St. Alphonsus
  189: { from: [29.92938, -90.07517], heading: 80, fov: 62 },
  // St. Andrew The Apostle
  190: { from: 'address', heading: 267 },
  // St. Angela Merici
  191: { from: 'address', heading: 49 },
  // St. Ann Church And Shrine
  192: { from: [30.0098, -90.19535], heading: 186, fov: 74 },
  // St. Anselm
  193: { from: 'pin', heading: 278 },
  // St. Anthony, Gretna
  194: { from: 'address', heading: 33 },
  // St. Anthony, Lafitte – St. Pius X Mission, Crown Point
  195: { from: [29.7347, -90.12568], heading: 45, fov: 39 },
  // St. Anthony of Padua - Luling
  196: { from: [29.92054, -90.36781], heading: 302, fov: 40 },
  // St. Anthony of Padua - New Orleans
  197: { from: 'address', heading: 229 },
  // St. Augustine
  198: { from: [29.96483, -90.06618], heading: 359, fov: 88 },
  // St. Benedict
  199: { from: 'pin', heading: 86 },
  // St. Benilde
  200: { from: 'address', heading: 95 },
  // St. Bonaventure
  201: { from: [29.9051, -90.205], heading: 159, fov: 63 },
  // St. Catherine of Siena
  202: { from: 'address', heading: 304 },
  // St. Charles Borromeo
  203: { from: 'pin', heading: 333 },
  // St. Christopher The Martyr
  204: { from: 'address', heading: 77 },
  // St. Clement of Rome
  205: { from: 'pin', heading: 96 },
  // St. Cletus
  206: { from: 'address', heading: 182 },
  // St. Dominic
  207: { from: 'address', heading: 3 },
  // St. Francis of Assisi
  208: { from: 'pin', heading: 118 },
  // St. Francis Xavier
  209: { from: 'address', heading: 261 },
  // St. Gabriel The Archangel
  210: { from: [30.01244, -90.03839], heading: 53, fov: 90 },
  // St. Gertrude
  211: { from: [29.82528, -90.46857], heading: 319, fov: 45 },
  // St. Hubert
  212: { from: 'address', heading: 353 },
  // St. James Major
  213: { from: 'address', heading: 177 },
  // St. Jane de Chantal, Abita Springs – St. Michael the Archangel Mission, Bush
  214: { from: 'address', heading: 96 },
  // St. Jerome
  215: { from: [30.0156, -90.23331], heading: 12, fov: 86 },
  // St. Joan of Arc
  217: { from: 'pin', heading: 104 },
  // Blessed Sacrament - St. Joan of Arc
  218: { from: 'pin', heading: 44 },
  // St. John Bosco
  219: { from: [29.86701, -90.08707], heading: 102, fov: 90 },
  // St. John of The Cross
  220: { from: [30.31683, -89.89188], heading: 66, fov: 48 },
  // St. John The Baptist - Edgard
  221: { from: [30.04477, -90.55792], heading: 253, fov: 78 },
  // St. John The Baptist - Folsom
  222: { from: 'address', heading: 71 },
  // St. John The Baptist - Paradis
  223: { from: 'pin', heading: 112 },
  // St. Joseph Church and Shrine, Gretna
  224: { from: 'address', heading: 123 },
  // St. Joseph - New Orleans
  225: { from: 'address', heading: 207 },
  // St. Joseph The Worker
  226: { from: 'pin', heading: 84 },
  // Our Lady of Lourdes - Violet
  227: { from: [29.90538, -89.894], heading: 288, fov: 35 },
  // St. Raymond-St. Leo the Great
  228: { from: 'address', heading: 258 },
  // St. Louis King of France
  229: { from: [30.01664, -90.1244], heading: 50, fov: 90 },
  // St. Maria Goretti
  230: { from: [30.03685, -89.99822], heading: 161, fov: 68 },
  // St. Mark
  231: { from: 'pin', heading: 274 },
  // St. Martha - Infant Jesus of Prague Mission
  232: { from: [29.86954, -90.05474], heading: 101, fov: 78 },
  // St. Mary of the Angels
  233: { from: 'address', heading: 13 },
  // Blessed Trinity
  236: { from: 'address', heading: 143 },
  // St. Patrick - St. John the Baptist - New Orleans
  237: { from: 'pin', heading: 170 },
  // St. Patrick, Port Sulphur-St. Ann Mission, Empire
  238: { from: 'pin', heading: 131 },
  // St. Paul The Apostle
  239: { from: [30.01128, -90.00771], heading: 218, fov: 70 },
  // St. Peter, Covington
  240: { from: 'pin', heading: 219 },
  // St. Peter
  241: { from: 'address', heading: 267 },
  // St. Peter Claver
  242: { from: 'pin', heading: 38 },
  // Sts. Peter And Paul
  243: { from: [30.38621, -89.75783], heading: 13, fov: 69 },
  // St. Philip Neri
  244: { from: 'pin', heading: 183 },
  // St. Pius X - New Orleans
  246: { from: 'address', heading: 2 },
  // St. Rita - Harahan
  247: { from: 'address', heading: 157 },
  // St. Rita - New Orleans
  248: { from: 'pin', heading: 57 },
  // St. Rosalie
  249: { from: 'pin', heading: 254 },
  // Good Shepherd Parish at St. Stephen's Church
  250: { from: 'address', heading: 228 },
  // Transfiguration of The Lord
  253: { from: [30.01633, -90.06045], heading: 65, fov: 88 },
  // Catholic Center at Tulane University
  254: { from: [29.94057, -90.12225], heading: 281, fov: 42 },
  // St. Louis Cathedral
  256: { from: 'pin', heading: 337 },
  // St. David
  258: { from: 'pin', heading: 284 },
  // Divine Mercy
  259: { from: [30.04352, -90.26919], heading: 174, fov: 40 },
  // Our Lady of Guadalupe
  261: { from: 'address', heading: 297 },
  // Our Lady of Lavang Mission
  271: { from: 'pin', heading: 171 },
  // National Shrine of Our Lady of Prompt Succor
  272: { from: 'pin', heading: 124 },
  // St. Joseph, Algiers
  273: { from: 'address', heading: 211 },
  // St. Nicholas of Myra Mission
  275: { from: 'pin', heading: 157 },
  // Assumption Of Mary, Avondale
  280: { from: 'address', heading: 334 },
  // St John the Baptist - NO
  283: { from: 'address', heading: 300 },
  // Mary, Help of Christians Church
  284: { from: 'pin', heading: 168 },
  // St. John Paul II Church
  285: { from: [29.92523, -90.21882], heading: 260, fov: 35 },
  // St. Josephine Bakhita
  286: { from: 'pin', heading: 22 },
  // St. Michael the Archangel Parish
  287: { from: 'pin', heading: 107 },
  // St. Martin de Porres Parish
  288: { from: [30.01633, -90.06045], heading: 65, fov: 88 },
};
