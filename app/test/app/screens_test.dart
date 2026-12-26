import 'dart:math';
import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// Every screen that the demo can open. The tests that every screen must pass
/// (section 7 of the PRD) run on all of them.
const paths = [
  '/today', '/today/tasks', '/leads', '/leads/lead-8', //
  '/leads/lead-2', '/leads/lead-9', '/leads/lead-1/edit', '/leads/new/type',
  '/leads/new/paste', '/leads/lead-1/proposal', '/leads/held',
  '/leads/import', '/leads/suggestions', '/leads/suggestions/demo-1',
  '/pipeline', '/pipeline/forecast', '/clients', '/clients/client-1',
  '/clients/new', '/clients/client-1/edit', '/money', '/money/recurring',
  '/money/recurring/new', '/money/recurring/schedule-1', '/documents',
  '/documents/contracts', '/documents/proposal/paper-1',
  '/documents/proposal/paper-1/edit', '/documents/contract/paper-2',
  '/documents/new/proposal', '/documents/new/contract', '/money/new/invoice',
  '/money/invoice/paper-3', '/money/invoice/paper-3/edit',
  '/projects', '/projects/time', '/projects/new',
  '/projects/work/project-1', '/projects/work/project-1/edit', '/calendar',
  '/calendar/booking/booking-1', '/analytics', '/analytics/leads',
  '/analytics/proposals', '/analytics/money', '/analytics/forecast',
  '/analytics/time', '/analytics/done', '/analytics/week',
  '/analytics/costs', '/assistant', '/assistant?about=lead&id=lead-1',
  '/assistant/history', '/automations', '/automations/new',
  '/automations/activity', '/automations/sequences',
  '/automations/sequences/new', '/notifications', '/more', '/search',
  '/search?q=app', '/nope', '/settings', '/settings/pipeline',
  '/settings/capture', '/settings/capture/forms',
  '/settings/capture/forms/demo-form', '/settings/capture/webhook',
  '/settings/capture/email', '/settings/capture/assignment',
  '/settings/capture/feeds', '/settings/capture/feeds/demo-search',
  '/settings/capture/feeds/new', '/settings/api',
  '/settings/api/webhooks/demo-endpoint', '/settings/api/webhooks/new',
  '/settings/help', '/settings/help/articles/how-to-use-the-api',
  '/settings/audit-log', '/settings/region', '/settings/appearance',
  '/settings/profile', '/settings/workspace', '/settings/team',
  '/settings/billing', '/settings/billing/plans', '/settings/scoring',
  '/settings/ai', '/settings/templates', '/settings/templates/emails',
  '/settings/templates/snippets', '/settings/templates/new',
  '/settings/email', '/settings/documents', '/settings/documents/clauses',
  '/settings/calendar', '/settings/booking', '/settings/booking/hours',
  '/settings/booking/types/new', '/settings/notifications',
];

void main() {
  for (final path in paths) {
    testWidgets('$path can be seen, heard and pressed by everybody', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      for (final look in ['light', 'dark']) {
        final app = await openApp(
          tester,
          path,
          demo: readDemo(),
          stored: {'demo.theme': look},
          height: 9000,
        );
        expect(pathOf(app), path.split('?').first, reason: 'is not moved on');
        final faults = [
          for (final weak in await weakText(tester)) 'weak colour: $weak',
          for (final node in controls(tester)) ...faultsOf(node, tester),
        ];
        expect(faults, isEmpty, reason: '$path $look');
        await tester.pumpWidget(const SizedBox());
      }
      semantics.dispose();
    });

    testWidgets('$path: the focus is always seen', (tester) async {
      await openApp(tester, path, demo: readDemo());
      for (var i = 0; i < 25; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final focused = FocusManager.instance.primaryFocus?.context;
        final box = focused?.findRenderObject();
        if (box is! RenderBox || !box.hasSize) continue;
        final place = box.localToGlobal(Offset.zero) & box.size;
        final bar = find.byWidgetPredicate((w) => named(w, '_Dock'));
        final free = bar.evaluate().isEmpty || isIn(focused!, '_Dock')
            ? 844.0
            : tester.getRect(bar).top;
        // A tall text field may go on below; its start is what must be seen.
        expect(
          place.top >= -1 && min(place.bottom, place.top + 40) <= free + 1,
          isTrue,
          reason: 'stop $i of $path is at $place, free until $free: $focused',
        );
      }
    });
  }
}

bool named(Widget widget, String type) => '${widget.runtimeType}' == type;

bool isIn(BuildContext context, String type) {
  var found = false;
  context.visitAncestorElements((above) {
    found = named(above.widget, type);
    return !found;
  });
  return found;
}

/// Everything that can be pressed.
List<SemanticsNode> controls(WidgetTester tester) {
  final all = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    if (node.getSemanticsData().hasAction(SemanticsAction.tap)) all.add(node);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return all;
}

double right(SemanticsNode node) {
  var rect = node.rect;
  for (SemanticsNode? n = node; n != null; n = n.parent) {
    if (n.transform case final to?) {
      rect = MatrixUtils.transformRect(to, rect);
    }
  }
  return rect.right;
}

List<String> faultsOf(SemanticsNode node, WidgetTester tester) {
  final data = node.getSemanticsData();
  final name = [data.label, data.tooltip, data.value, data.hint].join();
  final size = data.rect.size;
  // The layer behind a dialog closes it; Escape does the same.
  if (size.height >= 9000) return const [];
  // A row that scrolls sideways is cut off at the edge of the window.
  final cut = right(node) > 389;
  return [
    if (name.trim().isEmpty && !data.flagsCollection.isTextField)
      'no name: $node',
    if (!cut && (size.width < 47.9 || size.height < 47.9))
      'too small: "$name" $size',
    if (data.flagsCollection.isFocused == Tristate.none &&
        data.flagsCollection.isEnabled != Tristate.isFalse)
      'not for the keyboard: "$name"',
  ];
}

/// Texts whose colour stands out less than 4.5:1 (3:1 for large ones) from what
/// is behind them. The colour of the text is the one it was given; behind it is
/// the colour that most of its box has in the picture of the screen. The rule of
/// flutter_test guesses both from the picture and is wrong for small letters.
Future<List<String>> weakText(WidgetTester tester) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  final size = view.size;
  late ByteData picture;
  await tester.binding.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    picture = (await image.toByteData())!;
    image.dispose();
  });
  final weak = <String>[];
  for (final element in find.byType(RichText).hitTestable().evaluate()) {
    if (isOff(element)) continue;
    final box = element.renderObject! as RenderParagraph;
    final area = (box.localToGlobal(Offset.zero) & box.size).intersect(
      Offset.zero & size,
    );
    if (area.isEmpty) continue;
    final counts = <int, int>{};
    for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
      for (var x = area.left.ceil(); x < area.right.floor(); x++) {
        final at = picture.getUint32((y * size.width.toInt() + x) * 4);
        counts[at] = (counts[at] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) continue;
    final most = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final behind = Color(0xff000000 | most.key >> 8);
    box.text.visitChildren((span) {
      if (span is! TextSpan || (span.text?.trim() ?? '').isEmpty) return true;
      final style = span.style ?? box.text.style;
      final ink = style?.color ?? box.text.style?.color;
      if (ink == null || ink.a == 0) return true;
      final a = Color.alphaBlend(ink, behind).computeLuminance();
      final b = behind.computeLuminance();
      final ratio = (max(a, b) + 0.05) / (min(a, b) + 0.05);
      final points = style?.fontSize ?? 14;
      final bold = (style?.fontWeight ?? FontWeight.w400).value >= 700;
      final least = points >= 24 || bold && points >= 18.66 ? 3.0 : 4.5;
      if (ratio < least) {
        weak.add('${ratio.toStringAsFixed(2)} "${span.text}" $ink on $behind');
      }
      return true;
    });
  }
  return weak;
}

/// What cannot be used now needs no contrast.
bool isOff(Element element) {
  var off = false;
  element.visitAncestorElements((above) {
    final widget = above.widget;
    if (widget is Semantics && widget.properties.enabled == false ||
        widget is ButtonStyleButton && !widget.enabled) {
      off = true;
    }
    return !off;
  });
  return off;
}
