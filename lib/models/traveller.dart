enum TravellerKind { adult, child }

const _keep = Object();

/// One person on a trip. A plan holds people, not a head count, so an activity
/// can name exactly who is going and children can be priced by age.
class Traveller {
  final String id;
  final String name;
  final TravellerKind kind;

  /// Required for children (rates and age limits depend on it); optional for
  /// adults, who count as 18+.
  final int? age;

  /// "Me", "Partner", "Child", "Friend" — how they appear in Companions.
  final String relation;
  final bool isLead;

  /// Month and day only, as "MM-DD" — no year, so no birth date or exact age
  /// is kept (that's what [age] is for). Used only to notice a trip crossing
  /// it.
  final String? birthday;

  const Traveller({
    required this.id,
    required this.name,
    this.kind = TravellerKind.adult,
    this.age,
    this.relation = '',
    this.isLead = false,
    this.birthday,
  });

  bool get isChild => kind == TravellerKind.child;

  /// Age used for limits and rates.
  int get effectiveAge => age ?? (isChild ? 10 : 30);

  int? get birthdayMonth =>
      birthday == null ? null : int.tryParse(birthday!.split('-')[0]);

  int? get birthdayDay =>
      birthday == null ? null : int.tryParse(birthday!.split('-')[1]);

  /// Whether [date] is their birthday (any year).
  bool birthdayFalls(DateTime date) =>
      birthdayMonth == date.month && birthdayDay == date.day;

  /// First letter of the name, or empty when they haven't been named.
  String get initial => name.trim().isEmpty ? '' : name.trim()[0].toUpperCase();

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  /// Pass `age: null` to clear it (a child who becomes an adult), and
  /// `birthday: null` to clear that too.
  Traveller copyWith({
    String? name,
    TravellerKind? kind,
    Object? age = _keep,
    String? relation,
    bool? isLead,
    Object? birthday = _keep,
  }) => Traveller(
    id: id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    age: identical(age, _keep) ? this.age : age as int?,
    relation: relation ?? this.relation,
    isLead: isLead ?? this.isLead,
    birthday: identical(birthday, _keep) ? this.birthday : birthday as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    if (age != null) 'age': age,
    if (relation.isNotEmpty) 'relation': relation,
    if (isLead) 'lead': true,
    if (birthday != null) 'birthday': birthday,
  };

  factory Traveller.fromJson(Map<String, dynamic> j) => Traveller(
    id: j['id'],
    name: j['name'],
    kind: TravellerKind.values.byName(j['kind'] ?? 'adult'),
    age: j['age'],
    relation: j['relation'] ?? '',
    isLead: j['lead'] ?? false,
    birthday: j['birthday'],
  );

  @override
  bool operator ==(Object other) => other is Traveller && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Everyone travelling together.
class Party {
  /// The luxsav.com planner caps parties at 7.
  static const int maxSize = 7;

  final List<Traveller> travellers;

  const Party(this.travellers);

  int get size => travellers.length;
  int get adults => travellers.where((t) => !t.isChild).length;
  int get children => travellers.where((t) => t.isChild).length;
  bool get isFull => size >= maxSize;
  List<String> get ids => [for (final t in travellers) t.id];

  /// One room per two adults; children share. At least one.
  int get suggestedRooms => adults == 0 ? 1 : (adults / 2).ceil();

  Traveller? byId(String id) {
    for (final t in travellers) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// A traveller's first name, or "#2" (their place in the party) when they
  /// haven't been named. Empty for someone who isn't in the party.
  String label(String? id) {
    final t = id == null ? null : byId(id);
    if (t == null) return '';
    return t.name.trim().isEmpty
        ? '#${travellers.indexOf(t) + 1}'
        : t.firstName;
  }

  /// A party of unnamed adults, as the planner form starts out.
  factory Party.adults(int count) => Party([
    for (var i = 1; i <= count; i++)
      Traveller(id: 't$i', name: '', isLead: i == 1),
  ]);

  /// The party with the account holder as its first traveller: whoever books
  /// is always on the booking, by name. Unchanged when [name] is empty (no
  /// account yet) or already there.
  Party withLead(String name) {
    final n = name.trim();
    if (n.isEmpty) return this;
    if (travellers.isEmpty) return Party.adults(1).withLead(n);
    final first = travellers.first;
    if (first.name == n && first.isLead && !first.isChild) return this;
    return Party([
      first.copyWith(
        name: n,
        isLead: true,
        kind: TravellerKind.adult,
        age: null,
      ),
      for (final t in travellers.skip(1))
        t.isLead ? t.copyWith(isLead: false) : t,
    ]);
  }

  Party add(Traveller t) => size >= maxSize ? this : Party([...travellers, t]);

  Party remove(String id) => Party([
    for (final t in travellers)
      if (t.id != id) t,
  ]);

  Party replace(Traveller t) =>
      Party([for (final x in travellers) x.id == t.id ? t : x]);

  List<dynamic> toJson() => [for (final t in travellers) t.toJson()];

  factory Party.fromJson(List<dynamic> j) =>
      Party([for (final t in j) Traveller.fromJson(t as Map<String, dynamic>)]);
}
