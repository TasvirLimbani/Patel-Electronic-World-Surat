import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';

/// Swatches + hex field. Calls [onChanged] with every valid colour.
class ThemeColorPicker extends StatefulWidget {
  const ThemeColorPicker({super.key, required this.value, required this.onChanged});

  final Color value;
  final ValueChanged<Color> onChanged;

  @override
  State<ThemeColorPicker> createState() => _ThemeColorPickerState();
}

class _ThemeColorPickerState extends State<ThemeColorPicker> {
  late final _hex = TextEditingController(text: AppColors.toHex(widget.value));

  @override
  void didUpdateWidget(covariant ThemeColorPicker old) {
    super.didUpdateWidget(old);
    final hex = AppColors.toHex(widget.value);
    if (AppColors.parseHex(_hex.text) != widget.value) _hex.text = hex;
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.value.toARGB32();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in AppColors.themeChoices)
              Tooltip(
                message: AppColors.toHex(c),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    _hex.text = AppColors.toHex(c);
                    widget.onChanged(c);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: c.toARGB32() == current ? AppColors.textPrimary : Colors.white,
                        width: c.toARGB32() == current ? 3 : 2,
                      ),
                      boxShadow: AppColors.glow(c.withValues(alpha: 0.5)),
                    ),
                    child: c.toARGB32() == current
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                        : null,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: 200,
          child: TextFormField(
            controller: _hex,
            decoration: InputDecoration(
              hintText: '#2563EB',
              prefixIcon: Padding(
                padding: const EdgeInsets.all(10),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(color: widget.value, borderRadius: BorderRadius.circular(5)),
                ),
              ),
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
              LengthLimitingTextInputFormatter(7),
            ],
            validator: Validators.hexColor,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            onChanged: (v) {
              if (Validators.hexColor(v) == null) widget.onChanged(AppColors.parseHex(v)!);
            },
          ),
        ),
      ],
    );
  }
}

/// Mini mock-up showing how the colour looks on real components.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient(color),
              shape: BoxShape.circle,
              boxShadow: AppColors.glow(color),
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('#EW-1001', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                  child: const Text(
                    'Primary button',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
