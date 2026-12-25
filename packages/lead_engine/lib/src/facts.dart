/// How the user knows the client. The names are the ones of the database.
enum Relationship {
  pastClient,
  referral,
  contactedMe,
  invitedMe,
  publicPost,
  notSure,
}

enum BudgetKind { fixed, hourly }

/// How a lead came in.
enum LeadSource {
  typed,
  pasted,
  shared,
  email,
  form,
  booking,
  import,
  webhook,
  api,
  jobBoard,
}

/// A sign of trouble that is found in the words of a lead.
enum TextFlag { freeWork, offMarketplace, aiInstructions, suspiciousPayment }

/// An amount or a range, in the smallest unit of its currency.
class Budget {
  const Budget(this.minor, this.currency, {this.maxMinor, this.kind});

  final int minor;
  final int? maxMinor;
  final String currency;

  /// Null when not stated; it then counts as fixed price.
  final BudgetKind? kind;

  /// The amount that is compared: the middle of a range.
  int get compared => maxMinor == null ? minor : (minor + maxMinor!) ~/ 2;

  bool get hourly => kind == BudgetKind.hourly;
}

/// What a post says about the client's past. Null is "not stated".
class ClientSignals {
  const ClientSignals({
    this.paymentVerified,
    this.hires,
    this.hireRate,
    this.spent,
    this.ratingTenths,
    this.reviews,
    this.applicants,
  });

  factory ClientSignals.fromJson(Map<String, Object?> json) {
    final spent = json['spent'] as int?;
    return ClientSignals(
      paymentVerified: json['payment_verified'] as bool?,
      hires: json['hires'] as int?,
      hireRate: json['hire_rate'] as int?,
      spent: spent == null
          ? null
          : Budget(spent, json['spent_currency']! as String),
      ratingTenths: json['rating_tenths'] as int?,
      reviews: json['reviews'] as int?,
      applicants: json['applicants'] as int?,
    );
  }

  final bool? paymentVerified;
  final int? hires;

  /// In percent.
  final int? hireRate;
  final Budget? spent;

  /// Out of 50, so that no fraction is needed.
  final int? ratingTenths;
  final int? reviews;
  final int? applicants;

  Map<String, Object?> toJson() => {
    'payment_verified': ?paymentVerified,
    'hires': ?hires,
    'hire_rate': ?hireRate,
    if (spent case final spent?) ...{
      'spent': spent.minor,
      'spent_currency': spent.currency,
    },
    'rating_tenths': ?ratingTenths,
    'reviews': ?reviews,
    'applicants': ?applicants,
  };
}

/// What is known about the client from the workspace's own records.
enum LinkedClient { none, overdue, paidOrWon, noWorkYet }

/// Everything the score reads from one lead. Null is "not stated".
class LeadFacts {
  const LeadFacts({
    required this.title,
    this.source = LeadSource.typed,
    this.captured = '',
    this.description = '',
    this.budget,
    this.budgetConfirmed = true,
    this.skills = const [],
    this.client = const ClientSignals(),
    this.clientCountry,
    this.linkedClient = LinkedClient.none,
    this.relationship,
    this.postedAt,
    this.deadline,
    this.timelineStated = false,
    this.deliverablesStated,
    this.marketplace,
    this.flags = const {},
    this.cleared = const {},
  });

  final String title;
  final LeadSource source;

  /// The text as it came in.
  final String captured;

  /// What the user wrote about the work.
  final String description;
  final Budget? budget;

  /// False for a number that a stranger sent and nobody has checked.
  final bool budgetConfirmed;
  final List<String> skills;
  final ClientSignals client;
  final String? clientCountry;
  final LinkedClient linkedClient;
  final Relationship? relationship;
  final DateTime? postedAt;

  /// A day, without a time.
  final DateTime? deadline;
  final bool timelineStated;
  final bool? deliverablesStated;
  final String? marketplace;

  /// The words that caused each flag.
  final Map<TextFlag, String> flags;

  /// Names of the red flags the user called "Not a problem".
  final Set<String> cleared;

  /// The text that is judged for its length.
  String get text => description.trim().isEmpty ? captured : description;
}
