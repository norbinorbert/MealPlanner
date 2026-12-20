import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../core/theme/typography.dart';
import '../recipes/domain/recipe_catalog.dart';

/// Tells the user how current the recipes on screen are.
///
/// Shows a thin progress bar while stored recipes are being refreshed, and
/// an offline notice with a Retry action when the refresh failed and the
/// stored recipes may be out of date. Fresh recipes need no notice.
class RecipeFreshnessNotice extends StatelessWidget {
  const RecipeFreshnessNotice({
    super.key,
    required this.catalog,
    required this.onRetry,
  });

  final RecipeCatalog catalog;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    switch (catalog.freshness) {
      case RecipeFreshness.fresh:
        return const SizedBox.shrink();
      case RecipeFreshness.refreshing:
        return const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppDimensions.contentPaddingLarge,
          ),
          child: LinearProgressIndicator(
            minHeight: AppDimensions.refreshIndicatorHeight,
          ),
        );
      case RecipeFreshness.stale:
        final localizations = MaterialLocalizations.of(context);
        final savedOn = localizations.formatShortDate(catalog.fetchedAt);
        final savedAt = localizations.formatTimeOfDay(
          TimeOfDay.fromDateTime(catalog.fetchedAt),
        );
        return Container(
          margin: const EdgeInsets.symmetric(
            horizontal: AppDimensions.contentPaddingLarge,
          ),
          padding: const EdgeInsets.only(left: AppDimensions.contentPadding),
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(
              AppDimensions.cornerRadiusMedium,
            ),
          ),
          child: Row(
            spacing: AppDimensions.itemSpacingMedium,
            children: [
              const Icon(
                Icons.cloud_off,
                size: AppDimensions.iconSizeSmall,
                color: AppColors.contentSecondary,
              ),
              Expanded(
                child: Text(
                  'You are offline. Showing recipes saved on '
                  '$savedOn at $savedAt.',
                  style: AppTypography.bodySmall,
                ),
              ),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        );
    }
  }
}
