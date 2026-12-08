/// A photograph of the kind of food a restaurant serves, for one with no
/// photo or logo of its own: freely licensed pictures from Wikimedia Commons,
/// picked by hand so each shows the dish and nothing misleading (no people,
/// no brands). Shown as what it is: "a typical dish", never as the
/// restaurant's own food.
class CuisinePhoto {
  const CuisinePhoto._(this.dish, this.file, this.dir);

  /// What the photo shows, in a word or two ("Curry").
  final String dish;

  /// The file on Wikimedia Commons.
  final String file;

  /// Where Commons keeps it ("a/ab", from the MD5 of its name).
  final String dir;

  /// The picture, 500 or 960 pixels wide (sizes Commons keeps ready), from
  /// Wikimedia's image server directly: no redirect, open to apps.
  String url({int width = 800}) {
    final name = Uri.encodeComponent(file.replaceAll(' ', '_'));
    final w = width <= 500 ? 500 : 960;
    return 'https://upload.wikimedia.org/wikipedia/commons/thumb/'
        '$dir/$name/${w}px-$name';
  }

  /// Its page on Commons: author and licence.
  String get sourcePage =>
      'https://commons.wikimedia.org/wiki/File:'
      '${Uri.encodeComponent(file.replaceAll(' ', '_'))}';

  static const _pizza = CuisinePhoto._(
    'Pizza',
    'Eq it-na pizza-margherita sep2005 sml.jpg',
    'a/a3',
  );
  static const _curry = CuisinePhoto._('Curry', 'Indiandishes.jpg', '1/1e');
  static const _tacos = CuisinePhoto._('Tacos', 'Tacos 2.jpg', '7/71');
  static const _croissants = CuisinePhoto._(
    'Croissants',
    'Croissants au beurre (18953292873).jpg',
    'd/dc',
  );
  static const _coffee = CuisinePhoto._(
    'Cappuccino',
    'Roma - Cappuccini al caffè Tazza d\'Oro.jpg',
    '8/8a',
  );
  static const _bobotie = CuisinePhoto._('Bobotie', 'Bobotie-01.jpg', '3/3d');
  static const _braai = CuisinePhoto._(
    'Grilled meat',
    'Schweinefleisch auf Schwenkgrill.jpg',
    '1/13',
  );
  static const _seafood = CuisinePhoto._(
    'Seafood',
    'Skaldjursplatå.jpg',
    '6/6b',
  );
  static const _fishAndChips = CuisinePhoto._(
    'Fish and chips',
    'Fish and chips.jpg',
    '7/76',
  );
  static const _salad = CuisinePhoto._('Salad', 'Salad platter.jpg', '9/94');
  static const _tapas = CuisinePhoto._('Tapas', 'TapasenBarcelona.JPG', '4/46');
  static const _paella = CuisinePhoto._(
    'Paella',
    'Cooking a paella.jpg',
    'd/d5',
  );
  static const _kebab = CuisinePhoto._('Kebab', 'Lula kebab 2.jpg', '5/5b');
  static const _ramen = CuisinePhoto._(
    'Ramen',
    'Ramen, sopa de fideus.jpg',
    '2/23',
  );
  static const _sushi = CuisinePhoto._(
    'Sushi',
    'Various sushi, beautiful October night at midnight.jpg',
    '7/7a',
  );
  static const _periPeri = CuisinePhoto._(
    'Peri-peri chicken',
    '2018-02-03 Chicken Piri-Piri, Albufeira (1).JPG',
    '3/32',
  );

  /// The first word that matches wins, so the most particular come first.
  static const _rules = <(String, CuisinePhoto)>[
    (r'sushi|japan', _sushi),
    (r'ramen|noodle|chin|asian|thai|korea|vietnam|malay|peranakan', _ramen),
    (r'pizza|italian', _pizza),
    (r'indian|curry|pakistan|sri lank', _curry),
    (r'mexic|taco|tex-mex|latin', _tacos),
    (r'peri|piri|portug|mozambi|chicken', _periPeri),
    (r'fish and chips|fish_and_chips|british|pub', _fishAndChips),
    (r'seafood|fish|sea food|oyster', _seafood),
    (r'paella', _paella),
    (r'spanish|tapas', _tapas),
    (
      r'kebab|turk|lebanese|middle east|arab|greek|persian|mediterranean',
      _kebab,
    ),
    (r'south african|bobotie|cape malay', _bobotie),
    (
      r'african|braai|barbecue|bbq|grill|steak|regional|carnivore|zimbab|game',
      _braai,
    ),
    (r'coffee|café|cafe|\btea\b', _coffee),
    (r'bakery|pastry|brunch|breakfast|french|lunch', _croissants),
    (r'salad|vegetarian|vegan|healthy|international|fusion', _salad),
  ];

  /// The photo for a restaurant serving [cuisine] (and called [name], which
  /// often says it: "… Pizzeria", "… Coffee"). Every restaurant gets one.
  /// The cuisine it lists first leads ("African, Spanish" is African).
  static CuisinePhoto of(String? cuisine, {String name = ''}) {
    final parts = [
      ...(cuisine ?? '').split(RegExp(r'[,;]')).map((c) => c.trim()),
      name,
    ];
    for (final part in parts) {
      final text = part.toLowerCase();
      if (text.isEmpty) continue;
      for (final (pattern, photo) in _rules) {
        if (RegExp(pattern).hasMatch(text)) return photo;
      }
    }
    return _salad;
  }
}
