import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/gallery/presentation/gallery_sections.dart';
import 'package:tapish/features/gallery/presentation/long_strings.g.dart';
import 'package:tapish/features/leads/domain/lead.dart';
import 'package:tapish/features/leads/presentation/lead_row.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// L10N-03: every component with English or "long text", at three text sizes
/// and three widths, and every date, time, number and amount format.
class TextPage extends StatefulWidget {
  const TextPage({super.key});

  @override
  State<TextPage> createState() => _TextPageState();
}

class _TextPageState extends State<TextPage> {
  bool _long = true;
  int _size = 100;
  int _width = 390;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(TapishSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s2,
          children: [
            Text(
              'Text and formats',
              style: TapishType.titleLg.copyWith(color: context.colors.ink),
            ),
            TapishSegmented<bool>(
              options: const {false: 'English', true: 'Long text'},
              value: _long,
              onChanged: (v) => setState(() => _long = v),
            ),
            TapishSegmented<int>(
              options: const {100: '100%', 130: '130%', 200: '200%'},
              value: _size,
              onChanged: (v) => setState(() => _size = v),
            ),
            TapishSegmented<int>(
              options: const {320: '320', 390: '390', 768: '768'},
              value: _width,
              onChanged: (v) => setState(() => _width = v),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: TextFrame(
                long: _long,
                size: _size / 100,
                width: _width.toDouble(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The samples at one width, text size and language.
class TextFrame extends StatelessWidget {
  const TextFrame({
    required this.long,
    required this.size,
    required this.width,
    super.key,
  });

  final bool long;
  final double size;
  final double width;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(size), size: Size(width, 900)),
    child: Localizations.override(
      context: context,
      delegates: [if (long) const _LongDelegate()],
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
        decoration: BoxDecoration(
          border: Border.all(color: context.colors.rule),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_FormatSamples(), _UserText(), GallerySections()],
        ),
      ),
    ),
  );
}

class _FormatSamples extends StatelessWidget {
  const _FormatSamples();

  @override
  Widget build(BuildContext context) {
    final at = DateTime(2026, 12, 24, 14, 30);
    return GallerySection('Formats', [
      for (final date in DateStyle.values)
        TabularText(Formats(date: date).day(at)),
      for (final clock24 in [true, false])
        TabularText(Formats(clock24: clock24).time(at)),
      for (final number in NumberStyle.values) ...[
        TabularText(Formats(number: number).integer(1234567)),
        for (final money in const [
          Money(120000, 'USD'),
          Money(120000, 'EUR'),
          Money(120000, 'GBP'),
          Money(120000, 'JPY'),
        ])
          TabularText(Formats(number: number).money(money)),
      ],
    ]);
  }
}

/// What people may type or paste, in several scripts.
class _UserText extends StatelessWidget {
  const _UserText();

  static const _titles = [
    'Führerscheinprüfungsterminverwaltungssoftware',
    'Création d’un site pour une boulangerie à Montréal',
    'Разработка сайта для клиники',
    'تصميم متجر إلكتروني',
    '予約システムの開発',
    'क्लिनिक के लिए ऐप',
    'Fix 🐛 in https://example.com/a/very/long/address/without/any/spaces',
  ];

  @override
  Widget build(BuildContext context) => GallerySection('Text from people', [
    for (final title in _titles)
      LeadRow(
        lead: Lead(
          id: title,
          title: title,
          source: 'Email',
          origin: 'Own website',
          score: 68,
          stage: LeadStage.proposalSent,
          age: const Duration(hours: 3),
          value: const Money(1234567890, 'EUR'),
          monthly: true,
          parts: const [
            ScoreReason(ScorePart.budget, 25, 'Budget at or above your target'),
          ],
          flags: const [],
          text: title,
        ),
        onPressed: () {},
      ),
  ]);
}

class _LongDelegate extends LocalizationsDelegate<Strings> {
  const _LongDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<Strings> load(Locale locale) => SynchronousFuture(LongStrings());

  @override
  bool shouldReload(_LongDelegate old) => false;
}
