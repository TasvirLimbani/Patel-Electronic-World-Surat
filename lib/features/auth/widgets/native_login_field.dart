import 'package:flutter/material.dart';

import '../../../core/platform/native_input.dart';
import '../../../core/theme/app_colors.dart';

/// Login field for iOS web, drawn like the app's text fields around a real
/// HTML input. See [NativeInput] for why.
class NativeLoginField extends StatefulWidget {
  const NativeLoginField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    required this.autocomplete,
    required this.onEnter,
    required this.validator,
    this.inputMode = 'text',
    this.enterKeyHint = 'next',
    this.obscure = false,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String autocomplete;
  final String inputMode;
  final String enterKeyHint;
  final bool obscure;
  final Widget? suffix;
  final VoidCallback onEnter;
  final FormFieldValidator<String> validator;

  @override
  State<NativeLoginField> createState() => NativeLoginFieldState();
}

class NativeLoginFieldState extends State<NativeLoginField> {
  bool _focused = false;
  late final NativeInput _input = NativeInput(
    controller: widget.controller,
    placeholder: widget.hint,
    autocomplete: widget.autocomplete,
    inputMode: widget.inputMode,
    enterKeyHint: widget.enterKeyHint,
    obscure: widget.obscure,
    onEnter: () => widget.onEnter(),
    onFocusChange: (v) {
      if (mounted) setState(() => _focused = v);
    },
  );

  void focus() => _input.focus();
  void blur() => _input.blur();

  @override
  void didUpdateWidget(NativeLoginField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscure != widget.obscure) _input.setObscure(widget.obscure);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FormField<String>(
      validator: (_) => widget.validator(widget.controller.text),
      builder: (field) {
        final border = field.hasError
            ? AppColors.reject
            : (_focused ? theme.colorScheme.primary : AppColors.border);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border, width: _focused ? 1.4 : 1),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Icon(widget.icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
                  ),
                  Expanded(child: _input.view),
                  widget.suffix ?? const SizedBox(width: 12),
                ],
              ),
            ),
            if (field.hasError)
              Padding(
                padding: const EdgeInsets.only(left: 14, top: 6),
                child: Text(
                  field.errorText!,
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.reject),
                ),
              ),
          ],
        );
      },
    );
  }
}
