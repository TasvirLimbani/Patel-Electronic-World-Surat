import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'form_fields.dart';

/// One entry in a suggestion dropdown.
class SuggestionOption {
  const SuggestionOption({
    required this.fill,
    required this.title,
    this.subtitle,
    this.icon,
    this.data,
  });

  /// Text put into the field when chosen.
  final String fill;
  final String title;
  final String? subtitle;
  final IconData? icon;

  /// Anything the caller needs on selection (e.g. a Customer).
  final Object? data;
}

/// Text field with a dropdown of suggestions that filters as you type and
/// also shows the most common values when the field is focused and empty.
class SuggestionTextField extends StatefulWidget {
  const SuggestionTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.options,
    this.onSelected,
    this.hint,
    this.required = false,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.prefix,
    this.textCapitalization = TextCapitalization.none,
    this.maxOptions = 6,
    this.loading = false,
  });

  final String label;
  final TextEditingController controller;
  final List<SuggestionOption> options;
  final ValueChanged<SuggestionOption>? onSelected;
  final String? hint;
  final bool required;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix;
  final TextCapitalization textCapitalization;
  final int maxOptions;

  /// Suggestions are still loading.
  final bool loading;

  @override
  State<SuggestionTextField> createState() => _SuggestionTextFieldState();
}

class _SuggestionTextFieldState extends State<SuggestionTextField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Iterable<SuggestionOption> _filter(TextEditingValue value) {
    final q = value.text.trim().toLowerCase();
    final qDigits = q.replaceAll(RegExp(r'\D'), '');
    final matches = widget.options.where((o) {
      if (q.isEmpty) return true;
      // Hide the dropdown once the field already holds exactly this option.
      if (o.fill.toLowerCase() == q) return false;
      if (o.title.toLowerCase().contains(q) || o.fill.toLowerCase().contains(q)) return true;
      if ((o.subtitle ?? '').toLowerCase().contains(q)) return true;
      if (qDigits.length >= 3 && o.fill.replaceAll(RegExp(r'\D'), '').contains(qDigits)) {
        return true;
      }
      return false;
    });
    return matches.take(widget.maxOptions);
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(widget.label, required: widget.required),
        LayoutBuilder(
          builder: (context, constraints) => RawAutocomplete<SuggestionOption>(
            textEditingController: widget.controller,
            focusNode: _focus,
            optionsBuilder: _filter,
            displayStringForOption: (o) => o.fill,
            onSelected: (o) => widget.onSelected?.call(o),
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextFormField(
              controller: controller,
              focusNode: focusNode,
              validator: widget.validator,
              keyboardType: widget.keyboardType,
              inputFormatters: widget.inputFormatters,
              textCapitalization: widget.textCapitalization,
              textInputAction: TextInputAction.next,
              style: AppTheme.inputText(context),
              decoration: InputDecoration(
                hintText: widget.hint,
                prefixIcon: widget.prefix,
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                suffixIcon: widget.loading
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 1.8),
                        ),
                      )
                    : (widget.options.isEmpty
                        ? null
                        : const Icon(Icons.expand_more_rounded,
                            size: 20, color: AppColors.textSecondary)),
              ),
            ),
            optionsViewBuilder: (context, onSelected, options) => Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Material(
                  color: AppColors.white,
                  elevation: 8,
                  shadowColor: const Color(0xFF1E3A8A).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: 264, maxWidth: constraints.maxWidth),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, i) {
                        final o = options.elementAt(i);
                        final highlighted = AutocompleteHighlightedOption.of(context) == i;
                        return InkWell(
                          onTap: () => onSelected(o),
                          child: Container(
                            color: highlighted ? primary.withValues(alpha: 0.06) : null,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Icon(o.icon ?? Icons.history_rounded,
                                    size: 18, color: AppColors.textSecondary),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(o.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                              fontSize: 13.5, fontWeight: FontWeight.w500)),
                                      if (o.subtitle != null)
                                        Text(o.subtitle!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context).textTheme.labelSmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
