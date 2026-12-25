import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/gallery/presentation/gallery_sections.dart';

/// Every shared component in every state. For developers and testers, so its
/// own words are not in the translation file.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  bool? _dark;

  @override
  Widget build(BuildContext context) {
    final dark = _dark ?? Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: dark ? TapishTheme.coal : TapishTheme.paper,
      child: Builder(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(TapishSpace.s6),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: TapishSpace.s4,
                        runSpacing: TapishSpace.s2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Component gallery',
                            style: TapishType.titleLg.copyWith(
                              color: context.colors.ink,
                            ),
                          ),
                          TapishSegmented<bool>(
                            options: const {false: 'Paper', true: 'Coal'},
                            value: dark,
                            onChanged: (v) => setState(() => _dark = v),
                          ),
                          TapishButton(
                            label: 'Text and formats',
                            kind: ButtonKind.secondary,
                            onPressed: () => context.go(Routes.galleryText),
                          ),
                        ],
                      ),
                      const GallerySections(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
