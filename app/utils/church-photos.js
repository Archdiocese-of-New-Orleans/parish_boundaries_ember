// Churches whose Street View photo was checked by eye on December 23, 2026, keyed
// by location ID. The rest had no photo, or one of a neighbor’s house, a parking lot
// or trees, so no photo is shown for them.
//
// "from" is where Google looks for the photo: the map pin, the street address or
// the exact coordinates of a camera spot with a better view.
// "heading" is the compass direction the camera faces.
// "fov" is how wide the view is, in degrees. Smaller zooms in. It’s 90 by default.
// "pitch" is how far up the camera tilts, in degrees. It’s 8 by default.
// To adjust these by eye, run "npm run photos".
export default {
  // All Saints
  146: { from: 'address', heading: 257 },
  // Blessed Francis Xavier Seelos
  147: { from: [29.964595, -90.045802], heading: 9, fov: 120, pitch: 26 },
  // Center of Jesus The Lord
  148: { from: 'address', heading: 79, fov: 98 },
  // St. Edward The Confessor
  149: { from: [29.98362, -90.18696], heading: 325, fov: 78 },
  // Annunciation
  150: { from: 'pin', heading: 261 },
  // Ascension of Our Lord
  151: { from: [30.0839, -90.479665], heading: 208, fov: 120, pitch: 9 },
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
  159: { from: 'pin', heading: 184, fov: 120, pitch: 12 },
  // Holy Spirit (Algiers)
  160: { from: 'address', heading: 136 },
  // Immaculate Conception - Marrero
  161: { from: [29.89919, -90.095187], heading: 332, pitch: 7 },
  // Immaculate Conception - New Orleans
  162: { from: 'pin', heading: 227 },
  // Mary Queen of Peace
  164: { from: 'address', heading: 91 },
  // Mary Queen of Vietnam
  165: { from: [30.04023, -89.919], heading: 357, fov: 78 },
  // Mater Dolorosa
  166: { from: [29.948116, -90.129114], heading: 259, fov: 93, pitch: 16 },
  // Most Holy Trinity
  167: { from: [30.41183, -90.07241], heading: 283, fov: 51 },
  // Our Lady of Divine Providence
  168: { from: [29.98741, -90.22646], heading: 343, fov: 84 },
  // Our Lady of Grace
  169: { from: [30.05044, -90.53158], heading: 38, fov: 45 },
  // Our Lady of Lourdes - Slidell
  170: { from: 'pin', heading: 113, fov: 35, pitch: 2 },
  // Our Lady of Perpetual Help - Belle Chasse
  171: { from: 'pin', heading: 204 },
  // Our Lady of Perpetual Help - Kenner
  172: { from: [29.97541, -90.24743], heading: 73, fov: 69 },
  // Our Lady of Prompt Succor - Chalmette
  173: { from: 'address', heading: 294 },
  // Our Lady of Prompt Succor, Westwego – Holy Guardian Angels Mission, Bridge City
  174: { from: [29.908847, -90.145289], heading: 305, fov: 81, pitch: 17 },
  // Our Lady of The Angels
  175: { from: [29.92523, -90.21882], heading: 260, fov: 35 },
  // Our Lady of The Holy Rosary
  176: { from: 'address', heading: 275 },
  // Our Lady of The Lake
  177: { from: 'address', heading: 299 },
  // Our Lady of The Rosary
  178: { from: 'pin', heading: 212, pitch: 12 },
  // Our Lady Star of The Sea
  179: { from: [29.976979, -90.051959], heading: 10, fov: 120, pitch: 12 },
  // Resurrection of Our Lord
  180: { from: [30.02328, -89.97187], heading: 304, fov: 65 },
  // Sacred Heart
  181: { from: 'address', heading: 213 },
  // Sacred Heart of Jesus
  182: { from: 'pin', heading: 278 },
  // St. Agnes
  183: { from: 'address', heading: 186, fov: 120, pitch: 14 },
  // St. Bernard
  184: { from: [29.86706, -89.81842], heading: 35, fov: 35 },
  // St. Genevieve
  185: { from: 'address', heading: 263, fov: 120, pitch: 12 },
  // St. Luke The Evangelist
  186: { from: [30.290969, -89.730401], heading: 283, pitch: 1 },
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
  198: { from: [29.965145, -90.065916], heading: 303, fov: 120, pitch: 13 },
  // St. Benedict
  199: { from: 'pin', heading: 86 },
  // St. Benilde
  200: { from: 'address', heading: 95 },
  // St. Bonaventure
  201: { from: [29.9051, -90.205], heading: 159, fov: 63 },
  // St. Catherine of Siena
  202: { from: 'address', heading: 289, fov: 47, pitch: 10 },
  // St. Charles Borromeo
  203: { from: 'pin', heading: 333 },
  // St. Christopher The Martyr
  204: { from: 'address', heading: 77 },
  // St. Clement of Rome
  205: { from: 'pin', heading: 89, fov: 120, pitch: 5 },
  // St. Cletus
  206: { from: 'address', heading: 182 },
  // St. Dominic
  207: { from: 'address', heading: 359, fov: 93, pitch: 10 },
  // St. Francis of Assisi
  208: { from: 'pin', heading: 118 },
  // St. Francis Xavier
  209: { from: 'address', heading: 273, pitch: 15 },
  // St. Gabriel The Archangel
  210: { from: [30.012626, -90.038427], heading: 86, pitch: 2 },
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
  // St. Joachim
  216: { from: [29.80802, -90.113077], heading: 124, fov: 42, pitch: 1 },
  // St. Joan of Arc
  217: { from: 'pin', heading: 104 },
  // Blessed Sacrament - St. Joan of Arc
  218: { from: [29.947356, -90.134575], heading: 99, pitch: 10 },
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
  225: { from: 'address', heading: 216, fov: 120, pitch: 17 },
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
  // St. Mary Magdalen
  234: { from: [29.984662, -90.205755], heading: 17, pitch: 7 },
  // St. Matthew The Apostle
  235: { from: [29.962847, -90.221647], heading: 112, fov: 26, pitch: 3 },
  // Blessed Trinity
  236: { from: [29.949483, -90.10293], heading: 170, fov: 120, pitch: 7 },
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
  242: { from: 'pin', heading: 35, fov: 120, pitch: 18 },
  // Sts. Peter And Paul
  243: { from: [30.38621, -89.75783], heading: 13, fov: 69 },
  // St. Philip Neri
  244: { from: 'pin', heading: 183, fov: 37, pitch: 9 },
  // St. Pius X - New Orleans
  246: { from: [30.023748, -90.092011], heading: 36, pitch: 12 },
  // St. Rita - Harahan
  247: { from: [29.93581, -90.200399], heading: 173, fov: 81, pitch: 21 },
  // St. Rita - New Orleans
  248: { from: [29.955316, -90.114218], heading: 31, pitch: 9 },
  // St. Rosalie
  249: { from: 'pin', heading: 254 },
  // Good Shepherd Parish at St. Stephen's Church
  250: { from: [29.922262, -90.100367], heading: 255, pitch: 13 },
  // St. Theresa of Avila
  251: { from: [29.939474, -90.072638], heading: 30, fov: 120, pitch: 21 },
  // St. Thomas, Pointe-a-la-Hache – Assumption of Our Lady Mission, Braithwaite
  252: { from: [29.536903, -89.737734], heading: 127 },
  // Transfiguration of The Lord
  253: { from: [30.01633, -90.06045], heading: 65, fov: 88 },
  // Catholic Center at Tulane University
  254: { from: [29.94057, -90.12225], heading: 281, fov: 42 },
  // The Visitation of Our Lady
  255: { from: [29.855258, -90.109999], heading: 180 },
  // St. Louis Cathedral
  256: { from: 'pin', heading: 337 },
  // St. David
  258: { from: 'pin', heading: 284 },
  // Divine Mercy
  259: { from: [30.04352, -90.26919], heading: 174, fov: 40 },
  // Our Lady of Guadalupe
  261: { from: 'address', heading: 293, fov: 106, pitch: 21 },
  // Our Lady of Lavang Mission
  271: { from: 'pin', heading: 171 },
  // National Shrine of Our Lady of Prompt Succor
  272: { from: 'pin', heading: 124 },
  // St. Joseph, Algiers
  273: { from: 'address', heading: 211 },
  // St. Joseph Abbey Church
  274: { from: [30.526605, -90.113605], heading: 297, fov: 120, pitch: -16 },
  // St. Nicholas of Myra Mission
  275: { from: 'pin', heading: 157 },
  // Assumption Of Mary, Avondale
  280: { from: [29.892858, -90.213278], heading: 30, pitch: 6 },
  // St John the Baptist - NO
  283: { from: 'address', heading: 297, fov: 120, pitch: 27 },
  // Mary, Help of Christians Church
  284: { from: [29.9034, -90.085293], heading: 120, fov: 86, pitch: 11 },
  // St. John Paul II Church
  285: { from: [29.92523, -90.21882], heading: 260, fov: 35 },
  // St. Josephine Bakhita
  286: { from: 'pin', heading: 22 },
  // St. Michael the Archangel Parish
  287: { from: 'pin', heading: 107 },
  // St. Martin de Porres Parish
  288: { from: [30.01633, -90.06045], heading: 65, fov: 88 },
};
