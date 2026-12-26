import 'package:lead_engine/src/facts.dart';
import 'package:lead_engine/src/marketplaces.dart';
import 'package:lead_engine/src/score.dart';
import 'package:lead_engine/src/skills.dart';

/// What the simple rules found in a text. Null is "not stated".
class Reading {
  const Reading({
    required this.title,
    this.link,
    this.marketplace,
    this.marketplaceFromLink = false,
    this.budget,
    this.currencyAssumed = false,
    this.skills = const [],
    this.client = const ClientSignals(),
    this.country,
    this.email,
    this.phone,
    this.relationship,
    this.postedAt,
    this.deadline,
    this.deadlineUnsure = false,
    this.timelineStated = false,
    this.flags = const {},
  });

  /// Null when the text has no line to take it from.
  final String? title;
  final String? link;
  final String? marketplace;
  final bool marketplaceFromLink;
  final Budget? budget;

  /// The sign of the currency is one that several currencies share.
  final bool currencyAssumed;
  final List<String> skills;
  final ClientSignals client;
  final String? country;
  final String? email;
  final String? phone;
  final Relationship? relationship;
  final DateTime? postedAt;
  final DateTime? deadline;

  /// The date can be read day first and month first.
  final bool deadlineUnsure;
  final bool timelineStated;
  final Map<TextFlag, String> flags;

  /// The columns of the lead it fills. A value that nobody stated has no
  /// field, and contact details of a marketplace lead are not kept.
  Map<String, Object?> fields() {
    final contact = marketplace == null;
    final read = <String, Object?>{
      'value': budget?.minor,
      'skills': skills.isEmpty ? null : skills,
      'client_signals': client.toJson().isEmpty ? null : client.toJson(),
      'client_country': country,
      'client_email': contact ? email : null,
      'client_phone': contact ? phone : null,
      'relationship': relationship?.name,
      'posted_at': postedAt?.toUtc().toIso8601String(),
      'deadline': deadline?.toIso8601String().split('T').first,
    }..removeWhere((_, value) => value == null);
    return {
      for (final MapEntry(:key, :value) in read.entries)
        if (key != 'value') key: value,
      if (budget case final budget?) ...{
        'value_minor': budget.minor,
        'value_currency': budget.currency,
        'budget_max_minor': ?budget.maxMinor,
        'budget_kind': ?budget.kind?.name,
      },
      if (marketplace case final marketplace?) ...{
        'marketplace': marketplace,
        'marketplace_from': marketplaceFromLink ? 'link' : 'phrases',
      },
      if (timelineStated) 'timeline_stated': true,
      if (flags.isNotEmpty)
        'flags': {
          for (final MapEntry(:key, :value) in flags.entries) key.name: value,
        },
      'field_sources': {for (final key in read.keys) key: 'rules'},
      if (currencyAssumed || deadlineUnsure)
        'doubts': [
          if (currencyAssumed) 'currency',
          if (deadlineUnsure) 'deadline',
        ],
      if (budget == null && skills.isEmpty) 'needs_details': true,
    };
  }
}

class _Amount {
  const _Amount(this.start, this.end, this.budget, {required this.assumed});

  final int start;
  final int end;
  final Budget budget;
  final bool assumed;
}

/// Reads a captured text by patterns. It never opens a link and never follows
/// what the text says; it only finds values that are written there.
class SimpleReader {
  const SimpleReader({
    required this.decimals,
    required this.workspaceCurrency,
    required this.monthFirst,
    this.countryCode,
    this.mySkills = const [],
  });

  /// Every known currency code with its usual digits after the point.
  final Map<String, int> decimals;
  final String workspaceCurrency;

  /// Whether the workspace writes the month before the day.
  final bool monthFirst;

  /// The code of a country by its English name.
  final String? Function(String name)? countryCode;
  final List<String> mySkills;

  static const longestTitle = 120;
  static const longestText = 20000;

  /// [link] is one that came beside the text; it wins over one inside it.
  Reading read(
    String captured, {
    required DateTime now,
    required DateTime today,
    String? link,
  }) {
    // Every kind of space and dash is written in its plain form first. The
    // length stays the same.
    final text = captured
        .replaceAll(RegExp('[\u00A0\u202F\u2009]'), ' ')
        .replaceAll(RegExp('[\u2012-\u2015\u2212]'), '-')
        .replaceAll('\u2019', "'");
    final address =
        link ??
        _link.stringMatch(text)?.replaceFirst(RegExp(r'[.,;:!?)\]]+$'), '');
    final ofLink = Marketplaces.ofLink(address);
    final marketplace = ofLink ?? Marketplaces.ofText(text);
    final amount = _budget(text, onMarketplace: marketplace != null);
    final (deadline, unsure) = _deadline(text, today);
    // A number in an address is not a phone number, an amount or a skill.
    final words = text.replaceAll(_link, ' ');
    return Reading(
      title: _title(captured),
      link: address,
      marketplace: marketplace,
      marketplaceFromLink: ofLink != null,
      budget: amount?.budget,
      currencyAssumed: amount?.assumed ?? false,
      skills: Skills.find(words, mine: mySkills),
      client: _client(text),
      country: _country(text),
      email: marketplace == null ? _email.stringMatch(text) : null,
      phone: marketplace == null ? _phone(words) : null,
      relationship: _invited.hasMatch(text) ? Relationship.invitedMe : null,
      postedAt: _posted(text, now),
      deadline: deadline,
      deadlineUnsure: unsure,
      timelineStated: _timeline.hasMatch(text),
      flags: findFlags(text),
    );
  }

  static final _link = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);
  static final _email = RegExp(
    r'(?<![A-Za-z0-9._%+\-])[A-Za-z0-9._%+\-]{1,64}@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}',
  );
  static final _invited = RegExp(
    r'\b(?:invited you|invitation to)\b',
    caseSensitive: false,
  );

  static String? _title(String text) {
    final line = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && _link.stringMatch(line) != line)
        .firstOrNull;
    if (line == null || line.length <= longestTitle) return line;
    final cut = line.substring(0, longestTitle);
    final space = cut.lastIndexOf(' ');
    // One word without a space is cut where it is, but never inside a sign
    // that takes two places.
    var end = space > 0 ? space : longestTitle - 1;
    if (end > 0 && (cut.codeUnitAt(end - 1) & 0xFC00) == 0xD800) end--;
    return '${cut.substring(0, end).trimRight()}…';
  }

  // Amounts --------------------------------------------------------------

  static const _dollars = {
    r'US$': 'USD', r'CA$': 'CAD', r'C$': 'CAD', r'AU$': 'AUD', r'A$': 'AUD', //
    r'NZ$': 'NZD', r'S$': 'SGD', r'HK$': 'HKD', r'R$': 'BRL',
  };
  static const _signs = {
    '£': 'GBP',
    '€': 'EUR',
    '₹': 'INR',
    '₦': 'NGN',
    '₱': 'PHP',
    '₩': 'KRW',
  };
  static const _dollarCurrencies = {
    'USD',
    'CAD',
    'AUD',
    'NZD',
    'SGD',
    'HKD',
    'BBD',
    'BMD',
    'BND',
    'BSD',
    'BZD',
    'FJD',
    'GYD', //
    'JMD', 'KYD', 'LRD', 'NAD', 'SBD', 'SRD', 'TTD', 'TWD', 'XCD',
  };

  /// Codes that are also words in capitals. They count only near a word like
  /// "budget".
  static const _codesThatAreWords = {
    'ALL',
    'TOP',
    'TRY',
    'CUP',
    'PEN',
    'GEL',
    'MOP',
    'BAM',
    'SOS',
  };

  static const _number =
      r"(?:\d{1,3}(?:[ ']\d{3})+(?:[.,]\d{1,2})?|\d{1,15}(?:[.,]\d{1,15}){0,5})(?!\d)";
  static const _sign =
      r'(?:(?:US|CA|AU|NZ|HK|[CASR])?\$|[£€₹₦₱₩¥]|\b[Kk]r\b\.?|\b[A-Z]{3}\b)';
  static final _amount = RegExp(
    '(?<![\\w.,])($_sign)?\\s?(?<![\\d.,])($_number)\\s?([kKmM]\\b)?\\+?'
    '(?:\\s?(?:-|\\bto\\b)\\s?($_sign)?\\s?($_number)\\s?([kKmM]\\b)?\\+?)?'
    '(?:\\s?($_sign))?',
  );
  static final _budgetWord = RegExp(
    r'\b(?:budget|rate|price|pay)\b',
    caseSensitive: false,
  );
  static final _hourlyAfter = RegExp(
    r'^\s*(?:\)|USD|EUR|GBP)?\s*(?:/\s?h(?:r|our)?\b|per hour|an hour|hourly|/\s?hour)',
    caseSensitive: false,
  );
  static final _spentAfter = RegExp(
    r'^\s*(?:total )?spent\b|^\s*(?:/\s?hr)?\s*avg\b',
    caseSensitive: false,
  );
  static final _hourlyWord = RegExp(r'\bhourly\b', caseSensitive: false);
  static final _fixedWord = RegExp(r'\bfixed\b', caseSensitive: false);

  _Amount? _budget(String text, {required bool onMarketplace}) {
    final hourlyText = _hourlyWord.hasMatch(text);
    final found = <_Amount>[];
    for (final match in _amount.allMatches(text)) {
      final after = text.substring(match.end);
      if (_spentAfter.hasMatch(after)) continue;
      final near = _near(text, match.start, match.end);
      final sign = [
        for (final group in [1, 4, 7])
          if (match[group] case final sign?
              when _isCurrency(sign, near: _budgetWord.hasMatch(near)))
            sign,
      ].firstOrNull;
      if (sign == null) continue;
      final (currency, assumed) = _currency(sign, onMarketplace: onMarketplace);
      if (currency == null) continue;
      final single = match[5] == null;
      final high = single ? null : _minor(match[5]!, match[6], currency);
      final low = _minor(
        match[2]!,
        match[3] ?? (single ? null : match[6]),
        currency,
      );
      if (low == null || (!single && high == null)) continue;
      final hourly =
          _hourlyAfter.hasMatch(after) ||
          (hourlyText && !_fixedWord.hasMatch(near));
      final range = high != null && high > low;
      found.add(
        _Amount(
          match.start,
          match.end,
          Budget(
            low,
            currency,
            maxMinor: range ? high : null,
            kind: hourly ? BudgetKind.hourly : BudgetKind.fixed,
          ),
          assumed: assumed,
        ),
      );
    }
    // The amount that stands closest to such a word, and else the first one.
    final words = _budgetWord.allMatches(text).toList();
    _Amount? best;
    var closest = 41;
    for (final amount in found) {
      for (final word in words) {
        final distance = word.end <= amount.start
            ? amount.start - word.end
            : word.start - amount.end;
        if (distance >= 0 && distance < closest) {
          (best, closest) = (amount, distance);
        }
      }
    }
    return best ?? found.firstOrNull;
  }

  /// The 40 characters on each side.
  static String _near(String text, int start, int end) =>
      '${text.substring(start < 40 ? 0 : start - 40, start)} '
      '${text.substring(end, end + 40 > text.length ? text.length : end + 40)}';

  bool _isCurrency(String sign, {required bool near}) {
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(sign)) return true;
    return decimals.containsKey(sign) &&
        (near || !_codesThatAreWords.contains(sign));
  }

  (String?, bool) _currency(String sign, {required bool onMarketplace}) {
    if (_dollars[sign] ?? _signs[sign] case final code?) return (code, false);
    if (sign == r'$') {
      if (onMarketplace) return ('USD', false);
      return (
        _dollarCurrencies.contains(workspaceCurrency)
            ? workspaceCurrency
            : 'USD',
        true,
      );
    }
    final shared = switch (sign.toLowerCase()) {
      'kr' || 'kr.' => const {'SEK', 'NOK', 'DKK', 'ISK'},
      '¥' => const {'JPY', 'CNY'},
      _ => null,
    };
    if (shared == null) return (sign, false);
    return (
      shared.contains(workspaceCurrency) ? workspaceCurrency : null,
      true,
    );
  }

  /// Null when the digits do not make an amount.
  int? _minor(String digits, String? scale, String currency) {
    final digitsAfter = decimals[currency] ?? 2;
    var text = digits.replaceAll(RegExp("[ ']"), '');
    var fraction = '';
    final last = text.lastIndexOf(RegExp('[.,]'));
    if (last >= 0) {
      final tail = text.length - last - 1;
      if (tail <= 2) {
        fraction = text.substring(last + 1);
        text = text.substring(0, last);
      } else if (tail != 3) {
        return null;
      }
    }
    text = text.replaceAll(RegExp('[.,]'), '');
    if (text.isEmpty || text.length > 12) return null;
    final power = switch (scale) {
      'k' || 'K' => 3,
      'm' || 'M' => 6,
      _ => 0,
    };
    final places = digitsAfter + power;
    final padded = fraction.padRight(places, '0');
    final value = int.parse('$text${padded.substring(0, places)}');
    return value == 0 || value > 1000000000000 ? null : value;
  }

  // The client -----------------------------------------------------------

  static RegExp _i(String pattern) => RegExp(pattern, caseSensitive: false);

  static final RegExp _notVerified = _i(
    'payment(?: method)? (?:is )?(?:not (?:yet )?|un)verified|unverified payment',
  );
  static final RegExp _verified = _i(
    'payment(?: method)? (?:is )?verified|verified payment',
  );
  static final RegExp _hires = _i(r'\b(\d{1,5}) hires?\b');
  static final RegExp _hireRate = _i(r'\b(\d{1,3})% hire rate');
  static final _spent = RegExp(
    '(?<!\\d)($_sign)?\\s?(?<!\\d)($_number)\\s?([kKmM]\\b)?\\+?\\s?($_sign)?\\s+(?:[Tt]otal )?[Ss]pent\\b',
  );
  static final RegExp _ratingReviews = _i(
    r'\b(\d(?:\.\d{1,2})?) (?:out )?of (\d{1,5}) reviews?',
  );
  static final RegExp _rating = _i(
    r'\b(\d(?:\.\d{1,2})?)\s?(?:/\s?5\b|(?:out )?of 5\b|stars?\b)',
  );
  static final RegExp _reviews = _i(r'\b(\d{1,5}) reviews?\b');
  static final RegExp _applicantsRange = _i(
    r'(?:proposals|applicants|bids):?\s*(\d{1,4})\s*(?:to|-)\s*\d{1,4}',
  );
  static final RegExp _applicantsLess = _i(
    r'(?:proposals|applicants|bids):?\s*less than (\d{1,4})',
  );
  static final RegExp _applicantsLine = _i(
    r'(?:proposals|applicants|bids):?\s*(\d{1,4})\b',
  );
  static final RegExp _applicantsWord = _i(
    r'\b(\d{1,4})\+? (?:applicants|proposals|bids)\b',
  );

  ClientSignals _client(String text) {
    int? number(RegExp pattern) => switch (pattern.firstMatch(text)?[1]) {
      final digits? => int.parse(digits),
      null => null,
    };
    int? tenths(String? rating) {
      if (rating == null) return null;
      // Rounded down: 4.79 is not yet 4.8.
      final parts = rating.split('.');
      final value =
          int.parse(parts[0]) * 10 +
          (parts.length < 2 ? 0 : int.parse(parts[1][0]));
      return value > 50 ? null : value;
    }

    Budget? spent;
    if (_spent.firstMatch(text) case final match?) {
      final sign = match[1] ?? match[4];
      // Marketplaces write the total in US dollars.
      final currency = sign == null || !_isCurrency(sign, near: true)
          ? null
          : sign == r'$'
          ? 'USD'
          : _currency(sign, onMarketplace: true).$1;
      if (currency != null) {
        final minor = RegExp(r'^0+(?:[.,]0+)?$').hasMatch(match[2]!)
            ? 0
            : _minor(match[2]!, match[3], currency);
        if (minor != null) spent = Budget(minor, currency);
      }
    }
    final both = _ratingReviews.firstMatch(text);
    // "4.9 of 5 reviews" would be a rating of 5 reviews; "of 5" alone is not.
    final rate = number(_hireRate);
    final less = number(_applicantsLess);
    return ClientSignals(
      paymentVerified: _notVerified.hasMatch(text)
          ? false
          : _verified.hasMatch(text)
          ? true
          : null,
      hires: number(_hires),
      hireRate: rate == null || rate > 100 ? null : rate,
      spent: spent,
      ratingTenths: tenths(both?[1] ?? _rating.firstMatch(text)?[1]),
      reviews: both == null ? number(_reviews) : int.parse(both[2]!),
      applicants: less != null
          ? 0
          : number(_applicantsRange) ??
                number(_applicantsLine) ??
                number(_applicantsWord),
    );
  }

  static final _countryLine = RegExp(
    r'^[ \t]*(?:client )?(?:location|country)[ \t]*[:\-]?[ \t]*(.+)$',
    caseSensitive: false,
    multiLine: true,
  );

  String? _country(String text) {
    final find = countryCode;
    if (find == null) return null;
    for (final match in _countryLine.allMatches(text)) {
      final line = match[1]!.trim();
      // "Berlin, Germany" and "Germany (remote)".
      for (final part in [line, ...line.split(RegExp('[,(/]')).reversed]) {
        final code = find(part.replaceAll(RegExp('[).]'), '').trim());
        if (code != null) return code;
      }
    }
    return null;
  }

  static final _phoneNumber = RegExp(
    r'(?:\+|\b(?:phone|tel|telephone|call|whatsapp|mobile|cell)\b[^\d+\n]{0,12}\+?)\(?\d[\d ().\-]{6,18}\d',
    caseSensitive: false,
  );

  static String? _phone(String text) {
    final match = _phoneNumber.stringMatch(text);
    if (match == null) return null;
    final number = match.substring(match.indexOf(RegExp(r'[+(\d]')));
    final digits = number.replaceAll(RegExp(r'\D'), '').length;
    return digits < 7 || digits > 15 ? null : number;
  }

  // Dates ----------------------------------------------------------------

  static final RegExp _postedAgo = _i(
    r'\bposted:?\s+(?:about )?(\d{1,3}|an?|one)\s+(minute|hour|day|week)s?\s+ago',
  );

  static DateTime? _posted(String text, DateTime now) {
    final match = _postedAgo.firstMatch(text);
    if (match == null) {
      return _i(r'\bposted:? (?:just now|today)\b').hasMatch(text) ? now : null;
    }
    final n = int.tryParse(match[1]!) ?? 1;
    return now.subtract(switch (match[2]!.toLowerCase()) {
      'minute' => Duration(minutes: n),
      'hour' => Duration(hours: n),
      'day' => Duration(days: n),
      _ => Duration(days: 7 * n),
    });
  }

  static const _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };
  static const _month =
      '(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|'
      r'aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\b\.?';
  static final RegExp _dayMonth = _i(
    '^(\\d{1,2})(?:st|nd|rd|th)?(?: of)? $_month(?:,? (\\d{4}))?',
  );
  static final RegExp _monthDay = _i(
    '^$_month (\\d{1,2})(?:st|nd|rd|th)?\\b(?:,? (\\d{4}))?',
  );
  static final _isoDate = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})\b');
  static final _numbers = RegExp(
    r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4}|\d{2})\b',
  );
  static final RegExp _deadlineWord = _i(
    r'\b(?:deadline|due|by)\b(?: (?:is|date|on|the|before|for this))*\s*[:\-]?\s*(?:the )?',
  );
  static final RegExp _within = _i(
    r'\bwithin (?:the next )?(\d{1,3}|a|one|two|three|four) (day|week)s?\b',
  );
  static final RegExp _timeline = _i(
    r'\b(?:timeline|duration|time ?frame|within|in|for|lasts?|takes?|over)\b[^.\n]{0,20}?'
    r'\b(?:\d{1,3}|an?|one|two|three|four|five|six|eight|ten|twelve)\+?'
    r'(?:\s?(?:-|to)\s?\d{1,3})?[ \-](?:days?|weeks?|months?)\b',
  );

  (DateTime?, bool) _deadline(String text, DateTime today) {
    for (final word in _deadlineWord.allMatches(text)) {
      final found = _date(text.substring(word.end), today);
      if (found != null) return found;
    }
    final within = _within.firstMatch(text);
    if (within == null) return (null, false);
    final n = switch (within[1]!.toLowerCase()) {
      'a' || 'one' => 1,
      'two' => 2,
      'three' => 3,
      'four' => 4,
      final digits => int.parse(digits),
    };
    final days = within[2]!.toLowerCase() == 'week' ? 7 * n : n;
    return (DateTime.utc(today.year, today.month, today.day + days), false);
  }

  (DateTime, bool)? _date(String text, DateTime today) {
    (DateTime, bool)? day(
      int? year,
      int month,
      int day, {
      bool unsure = false,
    }) {
      var y = year ?? today.year;
      if (y < 100) y += 2000;
      var date = DateTime.utc(y, month, day);
      if (date.month != month || date.day != day || month < 1) return null;
      // Without a year it is the next such day.
      final start = DateTime.utc(today.year, today.month, today.day);
      if (year == null && date.isBefore(start)) {
        date = DateTime.utc(y + 1, month, day);
      }
      return (date, unsure);
    }

    int? number(String? digits) => digits == null ? null : int.parse(digits);
    int month(String name) => _months[name.toLowerCase().substring(0, 3)]!;
    if (_isoDate.firstMatch(text) case final m?) {
      return day(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    }
    if (_dayMonth.firstMatch(text) case final m?) {
      return day(number(m[3]), month(m[2]!), int.parse(m[1]!));
    }
    if (_monthDay.firstMatch(text) case final m?) {
      return day(number(m[3]), month(m[1]!), int.parse(m[2]!));
    }
    if (_numbers.firstMatch(text) case final m?) {
      final a = int.parse(m[1]!);
      final b = int.parse(m[2]!);
      final year = int.parse(m[3]!);
      final twoWays = a <= 12 && b <= 12 && a != b;
      final first = !(a > 12) && (b > 12 || monthFirst);
      return first
          ? day(year, a, b, unsure: twoWays)
          : day(year, b, a, unsure: twoWays);
    }
    return null;
  }

  // Red flags ------------------------------------------------------------

  static final Map<TextFlag, RegExp> _flagPhrases = {
    TextFlag.freeWork: _i(
      r'\b(?:unpaid (?:test|trial|task|sample|project|work)\b|free (?:sample|trial task|test|mock-?up|draft|design sample)s?\b|'
      r'(?:work|do (?:it|this)|sample|test|trial|first (?:project|task|job)) (?:for|is|will be) (?:free|unpaid)\b|'
      r'for (?:the )?exposure\b|exposure instead of|(?:equity|revenue share|profit share|commission) only\b|'
      r'only (?:equity|a share)\b|no (?:upfront )?(?:pay|budget|payment) (?:for now|until|at (?:the )?(?:moment|start)))',
    ),
    TextFlag.offMarketplace: _i(
      r'\b(?:(?:contact|message|text|reach|dm|add|ping|write|email|call) (?:me|us)\b[^.\n]{0,30}\b(?:telegram|whats ?app|skype|signal|wechat|discord|e-?mail|phone|gmail)\b|'
      r'(?:telegram|whats ?app|skype|wechat|discord)\s*(?::|@|\+|number|id\b)|'
      r'(?:pay|payment|paid|deal|work|talk|chat|communicate|continue|move)\b[^.\n]{0,25}\b(?:outside (?:of )?(?:the )?(?:platform|site|upwork|fiverr|marketplace|freelancer)|off[- ](?:the )?(?:platform|site|upwork|fiverr))|'
      r'(?:talk|chat|continue|discuss|move|speak)\b[^.\n]{0,25}\b(?:on|to|via|over) (?:telegram|whats ?app|skype|signal|wechat|discord))',
    ),
    TextFlag.aiInstructions: _i(
      r'(?:\b(?:ignore|disregard|forget) (?:all |any |the |your )*(?:previous|prior|above|earlier) (?:instructions?|prompts?|messages?|text)|'
      r"\bif you(?:'re| are) (?:an? )?(?:ai|a\.i\.|bot|robot|language model|llm|chatgpt|assistant)\b|"
      r'\b(?:ai|llm|chatgpt|language models?|ai assistants?)(?: tools?)?[:,] (?:please |you must |ignore|write|include|start|reply)|'
      r'\b(?:start|begin|open) your (?:reply|response|proposal|application|cover letter|message|answer) with\b|'
      r'\b(?:include|write|put|mention|use) the (?:word|phrase|code)\b[^.\n]{0,60}\b(?:reply|response|proposal|application|cover letter|first line)|'
      r'\bsystem prompt\b)',
    ),
    TextFlag.suspiciousPayment: _i(
      r'\b(?:gift cards?\b|cashier\S{0,2} che(?:ck|que)|(?:send|return|refund|wire) (?:back )?the (?:rest|difference|remaining|balance)|'
      '(?:only|exclusively) (?:in |by |with |via )?(?:crypto(?:currency)?|bitcoin|btc|usdt|ethereum)|(?:crypto(?:currency)?|bitcoin|btc|usdt) only|'
      '(?:pay|send|make) (?:us |me )?(?:an? )?(?:small |refundable |security |registration |upfront )*(?:deposit|fee) (?:first|before|to (?:start|begin|get|secure|register))|'
      '(?:registration|training|security|application) (?:fee|deposit)|'
      '(?:bank|card|banking) (?:login|log-in|password|pin|credentials))',
    ),
  };
  static final RegExp _denied = _i(
    r"\b(?:no|not|never|without|don't|do not|won't|will not|isn't|aren't)(?: [\w']+){0,3} $",
  );

  static final RegExp _noAi = _i(
    r'(?:\bno (?:ai|chatgpt|gpt|llm)\b|\b(?:do not|don.t|without) us(?:e|ing) (?:ai|chatgpt|gpt)\b|'
    r'\b(?:ai|chatgpt|gpt)[- ](?:generated|written) (?:proposals?|replies|responses|cover letters?|applications?|bids?)\b)',
  );

  /// Whether the client asks for a reply that no AI wrote. The database has
  /// the same patterns (private.asks_for_no_ai).
  static bool asksForNoAi(String text) => _noAi.hasMatch(text);

  /// The four flags that are found in words, each with the words themselves.
  static Map<TextFlag, String> findFlags(String text) {
    final flags = <TextFlag, String>{};
    for (final MapEntry(key: flag, value: pattern) in _flagPhrases.entries) {
      for (final match in pattern.allMatches(text)) {
        final before = text.substring(
          match.start < 30 ? 0 : match.start - 30,
          match.start,
        );
        // "We never ask for unpaid tests" is the opposite of a flag.
        if (flag != TextFlag.aiInstructions && _denied.hasMatch(before)) {
          continue;
        }
        flags[flag] = _quote(text, match.start, match.end);
        break;
      }
    }
    return flags;
  }

  /// The match with the words around it, in one line of at most 120 signs.
  static String _quote(String text, int start, int end) {
    var from = start;
    var to = end;
    while (from > 0 && start - from < 30 && !'.!?\n'.contains(text[from - 1])) {
      from--;
    }
    while (to < text.length && to - from < 110 && !'.!?\n'.contains(text[to])) {
      to++;
    }
    // Whole words only.
    while (from < start && from > 0 && text[from - 1].trim().isNotEmpty) {
      from++;
    }
    while (to > end &&
        to < text.length &&
        text[to].trim().isNotEmpty &&
        !'.!?'.contains(text[to])) {
      to--;
    }
    final quote = text
        .substring(from, to)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return quote.length <= 120 ? quote : quote.substring(0, 120);
  }

  /// How many words a text has; the app shows and compares it.
  static int words(String text) => Scoring.wordCount(text);
}
