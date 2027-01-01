// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:kernoid_l10n/l10n/app_localizations.dart';
import 'package:kernoid_ui/ui.dart';

/// Whether somebody reads with text so large that what usually is in one line needs more of them.
bool largeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(10) > 13;

/// A button that is only an icon, for everybody: 44 points wide and high, as Apple asks, and one thing with a name for a
/// screen reader. The kit's own is two there, of which one has no name and does nothing (OPEN: goes once the kit has it).
class IconAction extends StatelessWidget {
  const IconAction({super.key, required this.icon, required this.name, required this.onPressed, this.active = false});

  final IconData icon;
  final String name;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    excludeSemantics: true,
    button: true,
    enabled: onPressed != null,
    label: name,
    onTap: onPressed,
    child: KIconButton(icon: icon, tooltip: name, active: active, size: 44, onPressed: onPressed),
  );
}

/// Each text in here on its own for a screen reader. Otherwise Flutter reads texts beside each other as one, and if there is a
/// single button among them, they become part of its name.
Widget apart(Widget child) => Semantics(container: true, explicitChildNodes: true, child: child);

/// The bar on top of a page, with a way back if there is one.
class PageBar extends StatelessWidget {
  const PageBar({super.key, this.title, this.content, this.actions = const []});

  final String? title;

  /// Instead of a [title].
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => apart(
    KTopBar(
      titleWidget: content ?? BarTitle(title ?? ''),
      leading: (ModalRoute.of(context)?.canPop ?? false)
          ? IconAction(
              key: const ValueKey('back'),
              icon: KIcons.arrowLeft,
              name: AppLocalizations.of(context).back,
              onPressed: () => unawaited(Navigator.of(context).maybePop()),
            )
          : null,
      actions: actions,
    ),
  );
}

/// A title in the bar on top. The bar has one height, so its text grows to twice its size and no further; the pages below
/// it have no such limit.
class BarTitle extends StatelessWidget {
  const BarTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 2,
    child: Semantics(
      header: true,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: KText.heading(context.k).copyWith(fontSize: 17),
      ),
    ),
  );
}
