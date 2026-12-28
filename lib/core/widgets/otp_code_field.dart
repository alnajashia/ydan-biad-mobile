import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Jaib-style one-time-code entry, in the «يد بيد» brand
/// (orange focus, turquoise filled boxes, light + dark):
/// one square box per digit, auto-advance while typing,
/// backspace on an empty box moves to (and clears) the
/// previous box, and pasting the whole code into any box
/// distributes it across the boxes.
///
/// The joined code is published into [controller], so callers
/// keep reading `controller.text` exactly as with a plain
/// text field. Boxes always read left-to-right, even inside
/// the RTL Arabic screens.
class OtpCodeField extends StatefulWidget {
  const OtpCodeField({
    super.key,
    required this.controller,
    this.length = 6,
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onCompleted,
  });

  final TextEditingController controller;

  /// Number of digit boxes (the code length for this screen).
  final int length;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpCodeField> createState() => _OtpCodeFieldState();
}

class _OtpCodeFieldState extends State<OtpCodeField> {
  late final List<TextEditingController> _boxes;
  late final List<FocusNode> _nodes;

  /// Last published digit per box, to tell "typed over a filled
  /// box" (`'1'` → `'12'`) apart from a pasted code.
  late List<String> _last;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _boxes = List.generate(widget.length, (_) => TextEditingController());
    _nodes = List.generate(
      widget.length,
      (i) => FocusNode(onKeyEvent: (node, event) => _onKey(i, event)),
    );
    _last = List.filled(widget.length, '');
    _distribute(widget.controller.text);
    widget.controller.addListener(_onExternalChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onExternalChange);
    for (final box in _boxes) {
      box.dispose();
    }
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// Digits only, with Arabic-Indic digits (٠١٢٣…) folded to
  /// the Western digits the backend compares against.
  static String _digitsOf(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        buffer.writeCharCode(rune);
      } else if (rune >= 0x660 && rune <= 0x669) {
        buffer.writeCharCode(0x30 + rune - 0x660);
      } else if (rune >= 0x6F0 && rune <= 0x6F9) {
        buffer.writeCharCode(0x30 + rune - 0x6F0);
      }
    }
    return buffer.toString();
  }

  void _setBox(int index, String digit) {
    _boxes[index].value = TextEditingValue(
      text: digit,
      selection: TextSelection.collapsed(offset: digit.length),
    );
  }

  void _distribute(String code) {
    final digits = _digitsOf(code);
    for (var i = 0; i < widget.length; i++) {
      final digit = i < digits.length ? digits[i] : '';
      _setBox(i, digit);
      _last[i] = digit;
    }
  }

  /// The caller set/cleared the code from outside (e.g. after a
  /// resend) — mirror it into the boxes.
  void _onExternalChange() {
    if (_syncing) return;
    if (_digitsOf(widget.controller.text) == _last.join()) return;
    setState(() => _distribute(widget.controller.text));
  }

  String get _code => _boxes.map((box) => box.text).join();

  void _publish() {
    final code = _code;
    for (var i = 0; i < widget.length; i++) {
      _last[i] = _boxes[i].text;
    }
    _syncing = true;
    widget.controller.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    _syncing = false;
    if (mounted) setState(() {});
    widget.onChanged?.call(code);
    if (code.length == widget.length) widget.onCompleted?.call(code);
  }

  void _focusBox(int index) {
    final clamped = index.clamp(0, widget.length - 1);
    _nodes[clamped].requestFocus();
    final box = _boxes[clamped];
    box.selection = TextSelection(baseOffset: 0, extentOffset: box.text.length);
  }

  KeyEventResult _onKey(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _boxes[index].text.isEmpty &&
        index > 0) {
      // Backspace on an empty box: step back and clear that
      // digit, so repeated backspaces walk the code backwards.
      _setBox(index - 1, '');
      _focusBox(index - 1);
      _publish();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onBoxChanged(int index, String value) {
    final digits = _digitsOf(value);
    if (digits.length > 1) {
      final previous = _last[index];
      if (digits.length == 2 &&
          previous.isNotEmpty &&
          digits.startsWith(previous)) {
        // Typed over a filled box: keep the new digit, advance.
        _setBox(index, digits[1]);
        if (index < widget.length - 1) _focusBox(index + 1);
        _publish();
        return;
      }
      // Pasted (or autofilled) code: spread it from this box.
      var filled = 0;
      for (var i = index; i < widget.length && filled < digits.length; i++) {
        _setBox(i, digits[filled]);
        filled++;
      }
      _focusBox(index + filled);
      _publish();
      return;
    }
    _setBox(index, digits);
    if (digits.isNotEmpty && index < widget.length - 1) {
      _focusBox(index + 1);
    }
    _publish();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasError = widget.errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = AppSpacing.sm;
              final available =
                  constraints.maxWidth - gap * (widget.length - 1);
              final size = (available / widget.length).clamp(40.0, 58.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    SizedBox(
                      width: size,
                      height: size,
                      child: TextField(
                        key: ValueKey('otp-box-$i'),
                        controller: _boxes[i],
                        focusNode: _nodes[i],
                        enabled: widget.enabled,
                        autofocus: widget.autofocus && i == 0,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        keyboardType: TextInputType.number,
                        textInputAction: i == widget.length - 1
                            ? TextInputAction.done
                            : TextInputAction.next,
                        autofillHints: i == 0
                            ? const [AutofillHints.oneTimeCode]
                            : null,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9٠-٩۰-۹]'),
                          ),
                        ],
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                        cursorColor: AppColors.primary,
                        onChanged: (value) => _onBoxChanged(i, value),
                        onTap: () {
                          final box = _boxes[i];
                          box.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: box.text.length,
                          );
                        },
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _boxes[i].text.isNotEmpty
                              ? AppColors.secondaryTint(theme.brightness)
                              : theme.colorScheme.surfaceContainerLow,
                          contentPadding: EdgeInsets.zero,
                          border: _boxBorder(
                            hasError
                                ? AppColors.error
                                : _boxes[i].text.isNotEmpty
                                ? AppColors.secondary
                                : theme.dividerColor,
                            1.4,
                          ),
                          enabledBorder: _boxBorder(
                            hasError
                                ? AppColors.error
                                : _boxes[i].text.isNotEmpty
                                ? AppColors.secondary
                                : theme.dividerColor,
                            1.4,
                          ),
                          focusedBorder: _boxBorder(
                            hasError ? AppColors.error : AppColors.primary,
                            2.2,
                          ),
                          disabledBorder: _boxBorder(
                            isDark ? AppColors.borderDark : AppColors.border,
                            1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.errorText!,
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }

  OutlineInputBorder _boxBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
}

/// The head of every code-entry screen: the «يد بيد» logo, a
/// title, the "we sent a code" message and the phone number it
/// was sent to (always read left-to-right).
class OtpHeader extends StatelessWidget {
  const OtpHeader({
    super.key,
    this.title,
    required this.message,
    this.phone,
    this.logoWidth = 88,
    this.showLogo = true,
  });

  final String? title;
  final String message;
  final String? phone;
  final double logoWidth;

  /// False inside [AuthCard]-style screens that already head
  /// the card with the logo.
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        if (showLogo && logoWidth > 0)
          ClipRRect(
            borderRadius: AppRadius.borderXl,
            child: Image.asset(
              'assets/images/logo_ydan_biad.png',
              width: logoWidth,
              height: logoWidth,
              fit: BoxFit.cover,
            ),
          ),
        if (title != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            title!,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (phone != null && phone!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            phone!,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ],
    );
  }
}
