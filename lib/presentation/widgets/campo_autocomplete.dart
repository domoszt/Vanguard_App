// lib/presentation/widgets/campo_autocomplete.dart
import 'package:flutter/material.dart';
import '../../core/theme/vanguard_theme.dart';

class CampoAutocomplete extends StatefulWidget {
  final TextEditingController controller;
  final List<String> opcoes;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;

  const CampoAutocomplete({
    super.key,
    required this.controller,
    required this.opcoes,
    required this.label,
    this.hint,
    this.validator,
  });

  @override
  State<CampoAutocomplete> createState() => _CampoAutocompleteState();
}

class _CampoAutocompleteState extends State<CampoAutocomplete> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsBuilder: (TextEditingValue textEditingValue) {
        final query = textEditingValue.text.trim().toLowerCase();
        if (query.isEmpty) return const Iterable<String>.empty();
        return widget.opcoes.where(
          (option) => option.toLowerCase().contains(query),
        );
      },
      fieldViewBuilder: (
        BuildContext context,
        TextEditingController fieldController,
        FocusNode fieldFocusNode,
        VoidCallback onFieldSubmitted,
      ) {
        return TextFormField(
          controller: fieldController,
          focusNode: fieldFocusNode,
          validator: widget.validator,
          style: const TextStyle(color: VanguardColors.textPrimary),
          decoration: VanguardTheme.inputDecoration(
            label: widget.label,
            hint: widget.hint,
          ),
        );
      },
      optionsViewBuilder: (
        BuildContext context,
        AutocompleteOnSelected<String> onSelected,
        Iterable<String> options,
      ) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(context).size.width - 48,
              constraints: const BoxConstraints(maxHeight: 180),
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: VanguardColors.surface2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VanguardColors.borderSubtle),
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (BuildContext context, int index) {
                  final String option = options.elementAt(index);
                  return InkWell(
                    onTap: () => onSelected(option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 14.0,
                      ),
                      child: Text(
                        option,
                        style: const TextStyle(
                          color: VanguardColors.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
