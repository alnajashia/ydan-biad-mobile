import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Horizontal stepper from the approved design («طلب شحنة جديدة»):
/// numbered circles joined by a line; completed and current steps
/// are filled orange (white check / number), upcoming steps are
/// light grey — the reference design's progress language.
class StepProgressIndicator extends StatelessWidget {
  const StepProgressIndicator({
    super.key,
    required this.steps,
    required this.currentStep,
    this.numbers,
  });

  final List<String> steps;

  /// Explicit numbers to show inside the circles, when the design's
  /// numbering is not positional. Defaults to 1..n.
  final List<int>? numbers;

  /// Zero-based index of the active step.
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 17),
                child: Container(
                  height: 2,
                  color: i <= currentStep
                      ? AppColors.primary
                      : theme.colorScheme.outlineVariant,
                ),
              ),
            ),
          _StepNode(
            index: numbers?[i] ?? i + 1,
            label: steps[i],
            state: i < currentStep
                ? _StepState.done
                : i == currentStep
                ? _StepState.current
                : _StepState.upcoming,
          ),
        ],
      ],
    );
  }
}

enum _StepState { done, current, upcoming }

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.index,
    required this.label,
    required this.state,
  });
  final int index;
  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg, border) = switch (state) {
      _StepState.current => (
        AppColors.primary,
        AppColors.white,
        AppColors.primary,
      ),
      _StepState.done => (
        AppColors.primary,
        AppColors.white,
        AppColors.primary,
      ),
      _StepState.upcoming => (
        theme.colorScheme.surfaceContainerLow,
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.surfaceContainerLow,
      ),
    };
    return SizedBox(
      width: 76,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: border, width: 1.5),
            ),
            alignment: Alignment.center,
            child: state == _StepState.done
                ? Icon(Icons.check, size: 18, color: fg)
                : Text(
                    '$index',
                    style: theme.textTheme.labelMedium?.copyWith(color: fg),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: state == _StepState.current
                  ? AppColors.primary
                  : state == _StepState.upcoming
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
              fontWeight: state == _StepState.current
                  ? FontWeight.w800
                  : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
