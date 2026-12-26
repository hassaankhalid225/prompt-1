/// The six parts of a score, in the order they are shown.
enum ScorePart {
  budget(25),
  skills(25),
  client(20),
  clarity(10),
  timing(10),
  relationship(10);

  const ScorePart(this.usualWeight);

  final int usualWeight;
}

enum RedFlag {
  freeWork(20),
  farBelowMinimum(15),
  offMarketplace(25),
  deadlineTooClose(10),
  littleDetail(10),
  aiInstructions(5),
  suspiciousPayment(25);

  const RedFlag(this.points);

  final int points;
}

enum DealBreaker {
  belowMinimum,
  hourlyWork,
  fixedWork,
  paymentNotVerified,
  blockedKeyword,
  country,
  freeWork,
  deadlinePassed,
}

/// The user's own rules for a score.
class ScoringRules {
  const ScoringRules({
    required this.currency,
    this.weights = usualWeights,
    this.minimumFixed,
    this.targetFixed,
    this.minimumHourly,
    this.targetHourly,
    this.shortestNotice = 3,
    this.preferred = const [],
    this.blocked = const [],
    this.flagsOff = const {},
    this.dealBreakers = usualDealBreakers,
    this.countries = const [],
  });

  /// The rules as they were [saved], with the minimums of the profile.
  factory ScoringRules.of(
    Map<String, Object?>? saved, {
    required String currency,
    int? minimumFixed,
    int? minimumHourly,
  }) {
    final rules = ScoringRules.fromJson({...?saved, 'currency': currency})
        .copyWith(
          minimumFixed: () => minimumFixed,
          minimumHourly: () => minimumHourly,
        );
    // Targets in the currency from before say nothing in this one.
    return saved?['currency'] == currency
        ? rules
        : rules.copyWith(targetFixed: () => null, targetHourly: () => null);
  }

  factory ScoringRules.fromJson(Map<String, Object?> json) {
    List<String> words(String key) =>
        (json[key] as List<Object?>? ?? const []).cast<String>();
    final weights = json['weights'] as Map<String, Object?>? ?? const {};
    return ScoringRules(
      currency: json['currency']! as String,
      weights: [
        for (final part in ScorePart.values)
          weights[part.name] as int? ?? part.usualWeight,
      ],
      minimumFixed: json['minimum_fixed'] as int?,
      targetFixed: json['target_fixed'] as int?,
      minimumHourly: json['minimum_hourly'] as int?,
      targetHourly: json['target_hourly'] as int?,
      shortestNotice: json['shortest_notice'] as int? ?? 3,
      preferred: words('preferred'),
      blocked: words('blocked'),
      flagsOff: {
        for (final name in words('flags_off'))
          ?RedFlag.values.asNameMap()[name],
      },
      dealBreakers: json['deal_breakers'] == null
          ? usualDealBreakers
          : {
              for (final name in words('deal_breakers'))
                ?DealBreaker.values.asNameMap()[name],
            },
      countries: words('countries'),
    );
  }

  static const usualWeights = [25, 25, 20, 10, 10, 10];
  static const Set<DealBreaker> usualDealBreakers = {
    DealBreaker.blockedKeyword,
    DealBreaker.deadlinePassed,
  };
  static const mostKeywords = 30;

  /// The currency of the four amounts below, which are in its smallest unit.
  final String currency;

  /// In the order of [ScorePart]; they add up to 100.
  final List<int> weights;
  final int? minimumFixed;
  final int? targetFixed;
  final int? minimumHourly;
  final int? targetHourly;

  /// The fewest days before a deadline that the user takes work for.
  final int shortestNotice;
  final List<String> preferred;
  final List<String> blocked;
  final Set<RedFlag> flagsOff;
  final Set<DealBreaker> dealBreakers;
  final List<String> countries;

  int? minimum({required bool hourly}) => hourly ? minimumHourly : minimumFixed;

  int? target({required bool hourly}) {
    final minimum = this.minimum(hourly: hourly);
    return hourly
        ? targetHourly ?? (minimum == null ? null : minimum * 3 ~/ 2)
        : targetFixed ?? (minimum == null ? null : minimum * 2);
  }

  Map<String, Object?> toJson() => {
    'currency': currency,
    'weights': {
      for (final part in ScorePart.values) part.name: weights[part.index],
    },
    'minimum_fixed': minimumFixed,
    'target_fixed': targetFixed,
    'minimum_hourly': minimumHourly,
    'target_hourly': targetHourly,
    'shortest_notice': shortestNotice,
    'preferred': preferred,
    'blocked': blocked,
    'flags_off': [for (final flag in flagsOff) flag.name],
    'deal_breakers': [for (final breaker in dealBreakers) breaker.name],
    'countries': countries,
  };

  ScoringRules copyWith({
    String? currency,
    List<int>? weights,
    int? Function()? minimumFixed,
    int? Function()? targetFixed,
    int? Function()? minimumHourly,
    int? Function()? targetHourly,
    int? shortestNotice,
    List<String>? preferred,
    List<String>? blocked,
    Set<RedFlag>? flagsOff,
    Set<DealBreaker>? dealBreakers,
    List<String>? countries,
  }) => ScoringRules(
    currency: currency ?? this.currency,
    weights: weights ?? this.weights,
    minimumFixed: minimumFixed == null ? this.minimumFixed : minimumFixed(),
    targetFixed: targetFixed == null ? this.targetFixed : targetFixed(),
    minimumHourly: minimumHourly == null ? this.minimumHourly : minimumHourly(),
    targetHourly: targetHourly == null ? this.targetHourly : targetHourly(),
    shortestNotice: shortestNotice ?? this.shortestNotice,
    preferred: preferred ?? this.preferred,
    blocked: blocked ?? this.blocked,
    flagsOff: flagsOff ?? this.flagsOff,
    dealBreakers: dealBreakers ?? this.dealBreakers,
    countries: countries ?? this.countries,
  );

  /// The weights after one slider was moved to [value]. The others share what
  /// is left. Null when every other slider is locked.
  static List<int>? move(
    List<int> weights,
    int moved,
    int value, {
    Set<int> locked = const {},
  }) {
    final free = [
      for (var i = 0; i < weights.length; i++)
        if (i != moved && !locked.contains(i)) i,
    ];
    if (free.isEmpty) return null;
    var held = 0;
    for (final i in locked) {
      if (i != moved) held += weights[i];
    }
    final v = value.clamp(0, 100 - held);
    final rest = 100 - v - held;
    final before = free.fold<int>(0, (sum, i) => sum + weights[i]);
    final result = [...weights]..[moved] = v;
    final shares = share(rest, [
      for (final i in free)
        if (before == 0) 1 else weights[i],
    ]);
    for (final (n, i) in free.indexed) {
      result[i] = shares[n];
    }
    return result;
  }

  /// Splits [total] in proportion to [by]. Points lost to rounding go to the
  /// largest remainders, the earlier one on a tie.
  static List<int> share(int total, List<int> by) {
    final sum = by.fold<int>(0, (a, b) => a + b);
    final result = [for (final b in by) total * b ~/ sum];
    final order = [for (var i = 0; i < by.length; i++) i]
      ..sort((a, b) {
        final most = (total * by[b] % sum).compareTo(total * by[a] % sum);
        return most != 0 ? most : a.compareTo(b);
      });
    final missing = total - result.fold<int>(0, (a, b) => a + b);
    for (final i in order.take(missing)) {
      result[i]++;
    }
    return result;
  }
}
