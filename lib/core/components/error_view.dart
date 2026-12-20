import 'package:material_ui/material_ui.dart';

import '../theme/dimensions.dart';
import '../theme/typography.dart';

/// A centered error message with a button to recover, by default "Retry".
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.retryLabel = 'Retry',
  });

  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.contentPaddingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppDimensions.itemSpacingLarge,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyLarge,
            ),
            ElevatedButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
