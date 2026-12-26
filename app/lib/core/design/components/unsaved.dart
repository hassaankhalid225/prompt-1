import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Whether an open form holds words that are not saved.
class Unsaved extends Notifier<bool> {
  @override
  bool build() => false;

  // A setter would hide that this is a change of state.
  // ignore: use_setters_to_change_properties
  void set({required bool unsaved}) => state = unsaved;
}

final unsavedProvider = NotifierProvider<Unsaved, bool>(Unsaved.new);

/// Asks before typed words are lost, whichever way the form is left.
Future<bool> mayLeaveForm(BuildContext context) async {
  final scope = ProviderScope.containerOf(context);
  if (!scope.read(unsavedProvider)) return true;
  final s = Strings.of(context);
  final leave = await showTapishDialog<bool>(
    context,
    (context) => TapishDialog(
      title: s.discardTitle,
      text: s.discardText,
      actions: [
        TapishButton(
          label: s.discard,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context, true),
        ),
        TapishButton(
          label: s.keepEditing,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    ),
  );
  if (leave ?? false) scope.read(unsavedProvider.notifier).set(unsaved: false);
  return leave ?? false;
}

/// Tells the router that the form in it holds words that are not saved. The
/// route of the form asks with [mayLeaveForm].
class UnsavedForm extends ConsumerStatefulWidget {
  const UnsavedForm({required this.changed, required this.child, super.key});

  final bool changed;
  final Widget child;

  @override
  ConsumerState<UnsavedForm> createState() => _UnsavedFormState();
}

class _UnsavedFormState extends ConsumerState<UnsavedForm> {
  late final Unsaved _unsaved = ref.read(unsavedProvider.notifier);

  @override
  void didUpdateWidget(UnsavedForm old) {
    super.didUpdateWidget(old);
    if (widget.changed == old.changed) return;
    // A provider may not change while widgets are being built.
    scheduleMicrotask(() {
      if (mounted) _unsaved.set(unsaved: widget.changed);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
