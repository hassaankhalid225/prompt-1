import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The way into the demo, also from a link on a web page.
class EnterDemo extends ConsumerStatefulWidget {
  const EnterDemo({super.key});

  @override
  ConsumerState<EnterDemo> createState() => _EnterDemoState();
}

class _EnterDemoState extends ConsumerState<EnterDemo> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) => _enter());
  }

  Future<void> _enter() async {
    try {
      await ref.read(demoSwitchProvider).enter();
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Scaffold(
      body: SafeArea(
        child: _failed
            ? StateMessage(
                icon: TapishIcons.error,
                title: s.demoFailed,
                action: s.tryAgain,
                onAction: () {
                  setState(() => _failed = false);
                  unawaited(_enter());
                },
              )
            : SingleChildScrollView(child: ListSkeleton(label: s.demoLoading)),
      ),
    );
  }
}
