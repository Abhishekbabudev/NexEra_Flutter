import 'package:material_ui/material_ui.dart';

import '../core/theme/app_buttons.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_styles.dart';
import 'nx_icon.dart';

enum NavTab { today, addTask, stats, reminders }

/// The 72dp rounded bottom bar shared by all four screens
/// (`bg_bottom_nav.xml`, elevation 16dp).
class BottomNavBar extends StatelessWidget {
  const BottomNavBar({super.key, required this.current, required this.onTab});

  final NavTab current;
  final ValueChanged<NavTab> onTab;

  static const double height = AppStyles.navHeight;

  @override
  Widget build(BuildContext context) {
    // The Android bar sat above the system navigation bar (which was painted
    // white). Extending the white bar under it gives the identical look.
    final double inset = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: AppColors.bgBottomNav,
      elevation: AppStyles.navElevation,
      shadowColor: AppStyles.shadow,
      surfaceTintColor: AppStyles.surfaceTint,
      shape: AppStyles.navShape,
      child: Padding(
        padding: AppStyles.navPadding(inset),
        child: SizedBox(
          height: height,
          child: Row(
            children: <Widget>[
              _tab(NavTab.today, NxIcons.today, 'Today'),
              _tab(NavTab.addTask, NxIcons.add, 'Add Task'),
              _tab(NavTab.stats, NxIcons.stats, 'Stats'),
              _tab(NavTab.reminders, NxIcons.bell, 'Reminders'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(NavTab tab, NxIconData icon, String label) {
    final bool active = tab == current;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTab(tab),
        child: Padding(
          padding: AppButtons.padding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              NxIcon(icon, size: AppStyles.navIconSize),
              const SizedBox(height: 3),
              Text(label, style: AppButtons.navigationLabel(active)),
            ],
          ),
        ),
      ),
    );
  }
}
