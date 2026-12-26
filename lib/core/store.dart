import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'plant.dart';

class Plant {
  Plant({
    required this.id,
    required this.kind,
    required this.name,
    required this.pot,
    required this.every,
    required this.since,
    required this.wet,
    required this.at,
    List<DateTime>? drinks,
  }) : drinks = drinks ?? [];
  final String id;
  final Kind kind;
  String name;
  Pot pot;

  /// How many days one full pot lasts.
  int every;
  final DateTime since;

  /// How full the pot was at [at], from 0 to 1. It dries out from there.
  double wet;
  DateTime at;

  /// Every time the pot was filled to the top.
  final List<DateTime> drinks;

  double _daysSince(DateTime now) => now.difference(at).inMinutes / 1440;
  double level(DateTime now) => (wet - _daysSince(now) / every).clamp(0, 1);
  bool thirsty(DateTime now) => dueIn(now) == 0;

  /// Days until it needs water. 0 is today.
  int dueIn(DateTime now) {
    final full = level(now), left = full * every;
    return full < .15 || left < .6 ? 0 : left.round().clamp(1, 99);
  }

  /// Starts small, and grows a little with every drink.
  double get grown => (.5 + drinks.length * .125).clamp(0, 1);
  int age(DateTime now) => day(now).difference(day(since)).inDays + 1;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'name': name,
    'pot': pot.name,
    'every': every,
    'since': since.toIso8601String(),
    'wet': wet,
    'at': at.toIso8601String(),
    'drinks': [for (final d in drinks) d.toIso8601String()],
  };
  factory Plant.fromJson(Map<String, dynamic> j) => Plant(
    id: j['id'],
    kind: Kind.values.byName(j['kind']),
    name: j['name'],
    pot: Pot.values.byName(j['pot']),
    every: j['every'],
    since: DateTime.parse(j['since']),
    wet: (j['wet'] as num).toDouble(),
    at: DateTime.parse(j['at']),
    drinks: [for (final d in j['drinks']) DateTime.parse(d)],
  );
}

/// All app state, saved on the phone as one JSON document.
/// To add a backend, replace [_save] and [load].
class Store extends ChangeNotifier {
  Store._(this._prefs, this.clock);
  static const _key = 'sill';
  final SharedPreferences _prefs;
  final DateTime Function() clock;

  bool welcomed = false;
  String? email;
  String name = '';
  Pot face = Pot.coral;
  List<Plant> plants = [];

  bool get signedIn => email != null;
  DateTime get now => clock();
  List<Plant> get thirsty => [
    for (final p in plants)
      if (p.thirsty(now)) p,
  ];

  static Future<Store> load({DateTime Function() clock = DateTime.now}) async {
    final s = Store._(await SharedPreferences.getInstance(), clock);
    final saved = s._prefs.getString(_key);
    if (saved == null) return s;
    try {
      final j = jsonDecode(saved) as Map<String, dynamic>;
      final plants = [for (final p in j['plants']) Plant.fromJson(p)];
      final face = Pot.values.byName(j['face']);
      s
        ..welcomed = j['welcomed']
        ..email = j['email']
        ..name = j['name']
        ..face = face
        ..plants = plants;
    } catch (_) {
      // Damaged data must not lock anyone out. Keep a copy, start fresh.
      await s._prefs.setString('$_key-damaged', saved);
    }
    return s;
  }

  void _save() {
    _prefs.setString(
      _key,
      jsonEncode({
        'welcomed': welcomed,
        'email': email,
        'name': name,
        'face': face.name,
        'plants': [for (final p in plants) p.toJson()],
      }),
    );
    notifyListeners();
  }

  int _n = 0;
  String newId() => '${now.microsecondsSinceEpoch.toRadixString(36)}-${_n++}';

  // ---- Account ----

  void welcome() {
    welcomed = true;
    _save();
  }

  void signIn(String mail, String name, Pot face) {
    email = mail;
    editMe(name, face);
  }

  void editMe(String name, Pot face) {
    this.name = name;
    this.face = face;
    _save();
  }

  /// Everything stays on the phone for the next sign-in.
  void signOut() {
    email = null;
    _save();
  }

  void startOver() {
    welcomed = false;
    email = null;
    name = '';
    face = Pot.coral;
    plants = [];
    _save();
  }

  // ---- Plants ----

  Plant? plant(String id) => plants.where((p) => p.id == id).firstOrNull;

  /// A new plant comes home thirsty from the trip.
  Plant add(Kind kind, String name, Pot pot, int every) {
    final p = Plant(
      id: newId(),
      kind: kind,
      name: name,
      pot: pot,
      every: every,
      since: now,
      wet: .06,
      at: now,
    );
    plants.add(p);
    _save();
    return p;
  }

  void edit(Plant p, {String? name, Pot? pot, int? every}) {
    if (every != null) {
      // Changing the schedule doesn't change what is in the pot.
      p
        ..wet = p.level(now)
        ..at = now
        ..every = every;
    }
    p
      ..name = name ?? p.name
      ..pot = pot ?? p.pot;
    _save();
  }

  /// Call the result to undo.
  VoidCallback remove(Plant p) {
    final at = plants.indexOf(p);
    plants.removeAt(at);
    _save();
    return () {
      plants.insert(at.clamp(0, plants.length), p);
      _save();
    };
  }

  // ---- Water ----

  /// Some water from the can. True once the pot is full.
  bool pour(Plant p, double amount) {
    final before = p.level(now), full = before + amount >= 1;
    p
      ..wet = (before + amount).clamp(0, 1)
      ..at = now;
    if (full && before < 1) p.drinks.add(now);
    // Saved when the can is put down, not on every drop.
    full ? _save() : notifyListeners();
    return full;
  }

  void putDown() => _save();

  /// The whole pot at once, from the Week tab. Call the result to undo.
  VoidCallback fill(Plant p) {
    final (wet, at) = (p.wet, p.at);
    pour(p, 1);
    return () {
      p
        ..wet = wet
        ..at = at
        ..drinks.removeLast();
      _save();
    };
  }

  /// Who needs water on the day [ahead] days from now.
  List<Plant> dueOn(int ahead) => [
    for (final p in plants)
      if (ahead >= p.dueIn(now) && (ahead - p.dueIn(now)) % p.every == 0) p,
  ];

  /// Five plants, for looking around.
  void addSample() {
    final t = now;
    void put(Kind k, String name, Pot pot, double level, int drinks, int age) {
      final last = t.subtract(
        Duration(minutes: ((1 - level) * k.days * 1440).round()),
      );
      plants.add(
        Plant(
          id: newId(),
          kind: k,
          name: name,
          pot: pot,
          every: k.days,
          since: t.subtract(Duration(days: age)),
          wet: 1,
          at: last,
          drinks: [
            for (var i = drinks - 1; i >= 0; i--)
              last.subtract(Duration(days: i * k.days)),
          ],
        ),
      );
    }

    put(Kind.sunflower, 'Sunny', Pot.sky, .04, 6, 24);
    put(Kind.monstera, 'Monty', Pot.coral, .72, 5, 61);
    put(Kind.tulip, 'Tilly', Pot.lilac, .02, 4, 18);
    put(Kind.snake, 'Slash', Pot.butter, .5, 4, 130);
    put(Kind.pothos, 'Vera', Pot.snow, .05, 5, 44);
    _save();
  }
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child})
    : super(notifier: store);
  static Store of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

/// Midnight, in UTC so a clock change can't add or lose a day.
DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

String days(int n) => n == 1 ? '1 day' : '$n days';

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
