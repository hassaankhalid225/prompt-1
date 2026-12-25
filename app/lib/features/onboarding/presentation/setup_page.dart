import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// What the three setup steps share: progress, saving, and the way on.
class SetupPage extends ConsumerStatefulWidget {
  const SetupPage({
    required this.step,
    required this.title,
    required this.parts,
    required this.children,
    super.key,
    this.text,
    this.inSettings = false,
  });

  final SetupStep step;
  final String title;
  final String? text;

  /// The same fields as a part of the profile, without the steps.
  final bool inSettings;

  /// The parts that hold typed text, in the order of the page.
  final List<GlobalKey> parts;
  final List<Widget> Function(
    BuildContext context,
    MyWorkspace workspace,
    bool enabled,
  )
  children;

  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  bool _busy = false;
  String? _error;

  /// Stores what was typed. False when something was not taken.
  Future<bool> _keep() async {
    var all = true;
    for (final key in widget.parts) {
      final part = key.currentState;
      if (part is Saves && !await (part! as Saves).commit()) {
        if (all && key.currentContext != null && key.currentContext!.mounted) {
          await Scrollable.ensureVisible(key.currentContext!, alignment: .2);
        }
        all = false;
      }
    }
    return all;
  }

  Future<void> _leave({required bool mustKeep}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final kept = await _keep();
      if (mustKeep && !kept) return;
      await ref.read(myWorkspaceProvider.notifier).passStep(widget.step);
      if (!mounted) return;
      final next = widget.step.index + 1;
      context.go(
        next < SetupStep.values.length
            ? Routes.setup(SetupStep.values[next])
            : Routes.home,
      );
    } on SyncFailure {
      if (mounted) setState(() => _error = Strings.of(context).notSaved);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _skipSetup() {
    unawaited(_keep());
    unawaited(ref.read(myWorkspaceProvider.notifier).skipSetup());
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final workspace = ref.watch(myWorkspaceProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    final n = widget.step.index + 1;
    final all = SetupStep.values.length;
    if (widget.inSettings) {
      return SettingsPage(
        title: widget.title,
        text: widget.text,
        backTo: Routes.profile,
        children: switch (workspace) {
          AsyncValue(:final value?) => [
            if (!online)
              TapishBanner(title: s.needsConnection, kind: BannerKind.offline),
            ...widget.children(context, value, online),
          ],
          _ => [ListSkeleton(label: s.startLoading)],
        },
      );
    }
    return Title(
      color: c.ink,
      title: '${widget.title} · ${s.appName}',
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(TapishSpace.s6),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TapishSpace.s4,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          s.stepOf(n, all),
                          style: TapishType.label.copyWith(color: c.ink2),
                        ),
                        TapishButton(
                          label: s.skipSetup,
                          kind: ButtonKind.ghost,
                          onPressed: _skipSetup,
                        ),
                      ],
                    ),
                    ExcludeSemantics(
                      child: Row(
                        spacing: TapishSpace.s1,
                        children: [
                          for (var i = 0; i < all; i++)
                            Expanded(
                              child: Container(
                                height: TapishSpace.s1,
                                decoration: BoxDecoration(
                                  color: i < n ? c.ink : c.rule,
                                  borderRadius: BorderRadius.circular(
                                    TapishRadius.full,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: TapishSpace.s2),
                    Semantics(
                      header: true,
                      child: Text(
                        widget.title,
                        style: TapishType.titleLg.copyWith(color: c.ink),
                      ),
                    ),
                    if (widget.text != null)
                      Text(
                        widget.text!,
                        style: TapishType.body.copyWith(color: c.ink2),
                      ),
                    ...switch (workspace) {
                      AsyncValue(:final value?) => [
                        ...widget.children(context, value, online),
                        const SizedBox(height: TapishSpace.s2),
                        if (_error != null)
                          TapishBanner(title: _error!, kind: BannerKind.error),
                        if (!online)
                          TapishBanner(
                            title: s.needsConnection,
                            kind: BannerKind.offline,
                          ),
                        TapishButton(
                          label: s.continueLabel,
                          large: true,
                          expand: true,
                          loading: _busy,
                          loadingLabel: s.working,
                          onPressed: online
                              ? () => _leave(mustKeep: true)
                              : null,
                        ),
                        TapishButton(
                          label: s.skip,
                          kind: ButtonKind.ghost,
                          large: true,
                          expand: true,
                          onPressed: online && !_busy
                              ? () => _leave(mustKeep: false)
                              : null,
                        ),
                        if (widget.step.index > 0)
                          TapishButton(
                            label: s.back,
                            kind: ButtonKind.ghost,
                            large: true,
                            expand: true,
                            onPressed: () async {
                              await _keep();
                              if (!context.mounted) return;
                              context.go(
                                Routes.setup(
                                  SetupStep.values[widget.step.index - 1],
                                ),
                              );
                            },
                          ),
                      ],
                      AsyncError() => [
                        StateMessage(
                          icon: TapishIcons.error,
                          title: s.couldNotLoad,
                          action: s.tryAgain,
                          onAction: () => ref.invalidate(myWorkspaceProvider),
                        ),
                      ],
                      _ => [ListSkeleton(label: s.startLoading)],
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
