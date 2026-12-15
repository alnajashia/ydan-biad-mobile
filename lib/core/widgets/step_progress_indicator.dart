import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Horizontal stepper for the shipment wizard:
/// completed steps are filled teal with a white check, the current step
/// is filled brand orange, and upcoming steps are subtle muted surface.
class StepProgressIndicator extends StatelessWidget {
  const StepProgressIndicator({
    super.key,
    required this.steps,
    required this.currentStep,
    this.numbers,
    this.onStepTap,
  });

  /// Tapping a step header jumps to that step (Ahmed's request);
  /// the wizard validates forward jumps.
  final ValueChanged<int>? onStepTap;

  final List<String> steps;

  /// Explicit numbers to show inside the circles. Defaults to 1..n.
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
                padding: const EdgeInsets.only(top: 16),
                child: i <= currentStep
                    ? Container(height: 3, color: AppColors.secondary)
                    : i == currentStep + 1
                    ? Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 3,
                              color: AppColors.primary,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 3,
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ],
                      )
                    : Container(
                        height: 3,
                        color: theme.colorScheme.outlineVariant,
                      ),
              ),
            ),
          _StepNode(
            index: numbers?[i] ?? i + 1,
            label: steps[i],
            onTap: onStepTap == null ? null : () => onStepTap!(i),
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
    this.onTap,
  });
  final int index;
  final String label;
  final _StepState state;
  final VoidCallback? onTap;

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
        AppColors.secondary,
        AppColors.white,
        AppColors.secondary,
      ),
      _StepState.upcoming => (
        theme.colorScheme.surfaceContainerLow,
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.outline,
      ),
    };
    return SizedBox(
      width: 78,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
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
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: state == _StepState.current
                      ? AppColors.primary
                      : state == _StepState.done
                      ? AppColors.secondary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: state == _StepState.current
                      ? FontWeight.w800
                      : FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
