import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';
import '../theme/dimensions.dart';

class BottomNavigation extends StatelessWidget {
  const BottomNavigation({super.key, this.onItemTap, this.selectedIndex = 0});

  final ValueChanged<int>? onItemTap;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.contentPaddingSmall),
      child: Row(
        children: [
          NavigationItem(
            icon: Icons.wb_sunny_outlined,
            label: 'Today',
            selected: selectedIndex == 0,
            onTap: onItemTap == null ? null : () => onItemTap!(0),
          ),
          NavigationItem(
            icon: Icons.restaurant_menu,
            label: 'Meal Plan',
            selected: selectedIndex == 1,
            onTap: onItemTap == null ? null : () => onItemTap!(1),
          ),
          NavigationItem(
            icon: Icons.shopping_basket_outlined,
            label: 'Shopping List',
            selected: selectedIndex == 2,
            onTap: onItemTap == null ? null : () => onItemTap!(2),
          ),
          NavigationItem(
            icon: Icons.tune,
            label: 'Preferences',
            selected: selectedIndex == 3,
            onTap: onItemTap == null ? null : () => onItemTap!(3),
          ),
        ],
      ),
    );
  }
}

class NavigationItem extends StatelessWidget {
  const NavigationItem({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.contentPaddingSmall,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppDimensions.itemSpacing,
            children: [
              Icon(
                icon,
                size: AppDimensions.iconSizeMedium,
                color: selected ? AppColors.accent : AppColors.content,
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppTypography.bodyLarge.copyWith(
                    color: selected ? AppColors.accent : AppColors.content,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
