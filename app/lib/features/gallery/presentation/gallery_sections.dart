import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/brand.dart';
import 'package:tapish/core/design/components/calendar.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

const Map<String, PressState> _states = {
  'Default': PressState.rest,
  'Hover': PressState(hover: true),
  'Focus': PressState(focus: true),
  'Pressed': PressState(pressed: true),
  'Disabled': PressState(disabled: true),
};

void _nothing() {}

/// The sections of the gallery, without a page around them, so that the text
/// page and the picture tests can show them at any width and text size.
class GallerySections extends StatelessWidget {
  const GallerySections({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GallerySection('Brand', [BrandSymbol(size: 48)]),
        GallerySection('Type', [
          for (final (name, style) in [
            ('Display', TapishType.display),
            ('Title large', TapishType.titleLg),
            ('Title', TapishType.title),
            ('Title small', TapishType.titleSm),
            ('Heading', TapishType.heading),
            ('Heading small', TapishType.headingSm),
            ('Body large', TapishType.bodyLg),
            ('Body', TapishType.body),
            ('Body small', TapishType.bodySm),
            ('Label', TapishType.label),
            ('Caption', TapishType.caption),
          ])
            Text(name, style: style.copyWith(color: c.ink)),
          const Overline('Overline'),
          const TabularText('USD 1,234.50'),
        ]),
        GallerySection('Colours', [
          for (final (name, color) in [
            ('Background', c.bg),
            ('Background 2', c.bg2),
            ('Raised', c.surfaceRaised),
            ('Ink', c.ink),
            ('Ink 2', c.ink2),
            ('Ink 3', c.ink3),
            ('Rule', c.rule),
            ('Rule strong', c.ruleStrong),
            ('Crimson', c.crimson),
            ('Cold', c.heatColdLine),
            ('Mild', c.heatMildLine),
            ('Warm', c.heatWarmLine),
            ('Hot', c.heatHotLine),
          ])
            _Swatch(name, color),
        ]),
        GallerySection('Icons', [
          for (final icon in TapishIcons.all) TapishIcon(icon, color: c.ink),
        ]),
        for (final kind in ButtonKind.values)
          GallerySection('Button, ${kind.name}', [
            for (final MapEntry(:key, :value) in _states.entries)
              ForcedState(
                state: value,
                child: TapishButton(
                  label: key,
                  kind: kind,
                  onPressed: value.disabled ? null : _nothing,
                ),
              ),
            TapishButton(
              label: s.tryAgain,
              kind: kind,
              icon: TapishIcons.retry,
              onPressed: _nothing,
            ),
            TapishButton(
              label: 'Loading',
              kind: kind,
              loading: true,
              onPressed: _nothing,
            ),
            if (kind == ButtonKind.primary)
              TapishButton(
                label: s.trySample,
                large: true,
                onPressed: _nothing,
              ),
          ]),
        GallerySection('Icon button', [
          for (final MapEntry(:key, :value) in _states.entries)
            _Named(
              key,
              ForcedState(
                state: value,
                child: TapishIconButton(
                  icon: TapishIcons.close,
                  label: s.closeSidePane,
                  bordered: true,
                  onPressed: value.disabled ? null : _nothing,
                ),
              ),
            ),
        ]),
        GallerySection('Text field', [
          for (final (name, state, error, enabled) in [
            ('Default', PressState.rest, null, true),
            ('Hover', const PressState(hover: true), null, true),
            ('Focus', const PressState(focus: true), null, true),
            ('Error', PressState.rest, 'Enter an amount above 0.', true),
            ('Disabled', PressState.rest, null, false),
          ])
            SizedBox(
              width: 240,
              child: ForcedState(
                state: state,
                child: TapishField(
                  label: name,
                  hint: 'For example 1,500',
                  help: error == null ? 'In your own currency.' : null,
                  error: error,
                  enabled: enabled,
                ),
              ),
            ),
          SizedBox(
            width: 240,
            child: TapishField(
              label: s.searchLeads,
              hint: s.searchLeads,
              icon: TapishIcons.search,
            ),
          ),
          const SizedBox(
            width: 240,
            child: TapishField(label: 'Several lines', lines: 3),
          ),
        ]),
        for (final kind in CheckKind.values)
          GallerySection('Choice, ${kind.name}', [
            for (final value in [false, true])
              for (final MapEntry(:key, value: state) in _states.entries)
                ForcedState(
                  state: state,
                  child: TapishCheck(
                    label: '$key, ${value ? 'on' : 'off'}',
                    kind: kind,
                    value: value,
                    onChanged: state.disabled ? null : (_) {},
                  ),
                ),
          ]),
        GallerySection('Segments', [
          for (final enabled in [true, false])
            TapishSegmented<int>(
              options: {0: s.themeSystem, 1: s.themeLight, 2: s.themeDark},
              value: 1,
              onChanged: enabled ? (_) {} : null,
            ),
        ]),
        GallerySection('Meter', [
          for (final share in [0.0, 0.6, 1.4])
            TapishMeter(s.leads, Formats.of(context).integer(12), share),
        ]),
        GallerySection('Chip', [
          for (final MapEntry(:key, :value) in _states.entries)
            ForcedState(
              state: value,
              child: WordChip(
                text: value == PressState.rest ? s.demo : key,
                icon: TapishIcons.info,
                onPressed: value.disabled ? null : _nothing,
              ),
            ),
        ]),
        GallerySection('Pick chip', [
          for (final MapEntry(:key, :value) in _states.entries)
            ForcedState(
              state: value,
              child: PickChip(
                text: key,
                selected: false,
                onPressed: value.disabled ? null : _nothing,
              ),
            ),
          const PickChip(text: 'Selected', selected: true, onPressed: _nothing),
          const PickChip(text: 'Suggested', adds: true, onPressed: _nothing),
          const PickChip(text: 'Added', removes: true, onPressed: _nothing),
        ]),
        GallerySection('Choice field', [
          for (final MapEntry(:key, :value) in _states.entries)
            SizedBox(
              width: 240,
              child: ForcedState(
                state: value,
                child: ChoiceField(
                  label: key,
                  value: value == PressState.rest ? null : 'USD',
                  options: const {'USD': 'USD'},
                  help: value == PressState.rest ? s.defaultCurrencyHelp : null,
                  onPicked: value.disabled ? null : (_) {},
                ),
              ),
            ),
        ]),
        GallerySection('Word list', [
          SizedBox(
            width: 240,
            child: WordList(
              title: 'With words',
              addLabel: s.addKeyword,
              words: const ['Flutter', 'Figma'],
              suggestions: const ['Firebase'],
              onChanged: (_) {},
            ),
          ),
          SizedBox(
            width: 240,
            child: WordList(
              title: 'Off',
              addLabel: s.addKeyword,
              words: const ['Flutter'],
              onChanged: null,
            ),
          ),
        ]),
        GallerySection('Menu row', [
          for (final MapEntry(:key, :value) in _states.entries)
            SizedBox(
              width: 240,
              child: ForcedState(
                state: value,
                child: MenuRow(
                  label: value == PressState.rest ? s.demoReset : key,
                  icon: TapishIcons.retry,
                  detail: value.hover ? s.dataLine : null,
                  onPressed: value.disabled ? null : _nothing,
                ),
              ),
            ),
        ]),
        GallerySection('Score', [
          for (final size in ScoreSize.values) ScoreMark(86, size: size),
          for (final score in [12, 49, 68, 86]) ...[
            SizedBox(
              width: 200,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TapishSpace.s2,
                children: [ScoreMark(score), ScoreLine(score)],
              ),
            ),
          ],
        ]),
        const GallerySection('Score scale', [ScoreScale(68)]),
        GallerySection('Score explained', [
          Ledger(
            score: 12,
            entries: [
              LedgerEntry(s.partBudget, 'Budget far below your minimum', 0),
              LedgerEntry(s.partSkills, 'All 2 skills match', 25),
              LedgerEntry(s.partClient, 'Client details not stated', 10),
              LedgerEntry(s.partClarity, 'Clear scope', 10),
              LedgerEntry(s.partTiming, 'Fresh and open', 9),
              LedgerEntry(s.partRelationship, 'Public post', 3),
              LedgerEntry(s.redFlag, 'Wants to move off Upwork', -25),
              LedgerEntry(
                s.redFlag,
                'Far below your minimum',
                -15,
                action: 'Not a problem',
                onAction: _nothing,
              ),
              LedgerEntry(s.redFlag, 'Text aimed at AI tools', -5),
            ],
          ),
        ]),
        GallerySection('Band filter', [
          BandFilter(
            counts: const {
              HeatBand.hot: 4,
              HeatBand.warm: 5,
              HeatBand.mild: 2,
              HeatBand.cold: 0,
            },
            value: HeatBand.warm,
            onChanged: (_) {},
          ),
        ]),
        GallerySection('Stage', [
          for (final stage in LeadStage.values) StageStamp(stage),
          for (final stage in LeadStage.values) StageTag(stage),
          const StageStepper(LeadStage.proposalSent),
        ]),
        const GallerySection('Tags', [
          ReasonTag('Budget at or above your target'),
          ReasonTag('Skills not stated', sign: ReasonSign.minus),
          ReasonTag('Asks for free work', sign: ReasonSign.flag),
          OriginMark('Written by AI'),
          OriginMark('From your template', ai: false),
          OverdueFlag('5 days late'),
          CountBadge(3),
          CountBadge(120),
        ]),
        GallerySection('Banner', [
          TapishBanner(title: s.demoIntroTitle, text: s.demoIntro),
          TapishBanner(
            kind: BannerKind.warning,
            title: s.duplicateTitle,
            text: s.duplicateText('E-commerce site speed-up'),
          ),
          TapishBanner(
            kind: BannerKind.error,
            title: s.demoFailed,
            action: TapishButton(
              label: s.tryAgain,
              kind: ButtonKind.secondary,
              onPressed: _nothing,
            ),
          ),
          const TapishBanner(
            kind: BannerKind.offline,
            title: "You're offline. Changes will sync when you're back.",
          ),
        ]),
        GallerySection('Card and line', [
          SizedBox(
            width: 280,
            child: TapishCard(child: Text(s.tagline, style: TapishType.body)),
          ),
          SizedBox(
            width: 280,
            child: TapishCard(
              raised: true,
              child: Text(s.tagline, style: TapishType.body),
            ),
          ),
          const MeaningLine(value: .4),
        ]),
        GallerySection('Loading', [
          const TapishSpinner(),
          ListSkeleton(label: s.demoLoading, rows: 2),
        ]),
        GallerySection('Empty, error, not found', [
          StateMessage(
            title: s.noMatch,
            action: s.clearFilters,
            onAction: _nothing,
          ),
          StateMessage(
            icon: TapishIcons.error,
            title: s.demoFailed,
            action: s.tryAgain,
            onAction: _nothing,
          ),
        ]),
        const GallerySection('Done for you', [
          DoneRow(
            what: 'Prepared a proposal draft',
            why: 'Score 82, at or above your draft line of 80',
          ),
        ]),
        GallerySection('Dialog', [
          TapishDialog(
            title: s.demoReset,
            text: s.demoResetText,
            actions: [
              TapishButton(
                label: s.cancel,
                kind: ButtonKind.ghost,
                onPressed: _nothing,
              ),
              TapishButton(label: s.demoReset, onPressed: _nothing),
            ],
          ),
          CalendarDialog(
            title: s.deadline,
            today: DateTime(2026, 12, 25),
            selected: DateTime(2026, 12, 15),
          ),
          const CurrencyDialog(),
        ]),
      ],
    );
  }
}

class GallerySection extends StatelessWidget {
  const GallerySection(this.title, this.children, {super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: TapishSpace.s8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TapishType.headingSm.copyWith(color: context.colors.ink2),
        ),
        const SizedBox(height: TapishSpace.s2),
        Container(height: 1, color: context.colors.rule),
        const SizedBox(height: TapishSpace.s4),
        Wrap(
          spacing: TapishSpace.s5,
          runSpacing: TapishSpace.s4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        ),
      ],
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) => _Named(
    name,
    Container(
      width: 64,
      height: 40,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: context.colors.rule),
        borderRadius: BorderRadius.circular(TapishRadius.sm),
      ),
    ),
  );
}

class _Named extends StatelessWidget {
  const _Named(this.name, this.child);

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      child,
      Text(
        name,
        style: TapishType.caption.copyWith(color: context.colors.ink2),
      ),
    ],
  );
}
