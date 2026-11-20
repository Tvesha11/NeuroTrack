import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'glass.dart';

/// Glass text field with a visible label, focus ring and inline error.
class NTTextField extends StatefulWidget {
  const NTTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.autofillHints,
    this.onSubmitted,
    this.onChanged,
    this.focusNode,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.helper,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String value)? validator;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final bool enabled;
  final TextCapitalization textCapitalization;
  final Widget? helper;

  /// Hard limit on characters (no counter is shown).
  final int? maxLength;

  @override
  State<NTTextField> createState() => _NTTextFieldState();
}

class _NTTextFieldState extends State<NTTextField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final errorColor = p.ink(NTColors.rose);
    return FormField<String>(
      initialValue: widget.controller.text,
      validator: widget.validator == null ? null : (_) => widget.validator!(widget.controller.text.trim()),
      builder: (state) {
        final error = state.errorText;
        final ring = error != null ? errorColor : (_focus.hasFocus ? p.accent : Colors.transparent);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: Space.xs, bottom: Space.sm),
              child: Text(widget.label, style: NTType.subhead.copyWith(color: p.textSecondary)),
            ),
            AnimatedContainer(
              duration: Motion.fast,
              foregroundDecoration: ShapeDecoration(
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                  side: BorderSide(color: ring, width: 1.5),
                ),
              ),
              child: GlassSurface(
                radius: Radii.md,
                strong: true,
                child: Row(
                  children: [
                    if (widget.icon != null)
                      Padding(
                        padding: const EdgeInsets.only(left: Space.lg, right: Space.xs),
                        child: Icon(widget.icon, size: 20, color: _focus.hasFocus ? p.accent : p.textTertiary),
                      ),
                    Expanded(
                      child: TextField(
                        controller: widget.controller,
                        focusNode: _focus,
                        enabled: widget.enabled,
                        obscureText: widget.obscure && _hidden,
                        keyboardType: widget.keyboardType,
                        textInputAction: widget.textInputAction,
                        autofillHints: widget.autofillHints,
                        textCapitalization: widget.textCapitalization,
                        inputFormatters: widget.maxLength == null ? null : [LengthLimitingTextInputFormatter(widget.maxLength)],
                        autocorrect: !widget.obscure,
                        enableSuggestions: !widget.obscure,
                        style: NTType.body.copyWith(color: p.textPrimary),
                        onSubmitted: widget.onSubmitted,
                        onChanged: (v) {
                          state.didChange(v);
                          widget.onChanged?.call(v);
                        },
                        decoration: InputDecoration(
                          hintText: widget.hint,
                          hintStyle: NTType.body.copyWith(color: p.textTertiary),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.fromLTRB(widget.icon == null ? Space.lg : Space.sm, 17, Space.lg, 17),
                        ),
                      ),
                    ),
                    if (widget.obscure)
                      Semantics(
                        button: true,
                        label: _hidden ? 'Show password' : 'Hide password',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _hidden = !_hidden),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(_hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash, size: 20, color: p.textTertiary),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: Motion.fast,
              alignment: Alignment.topLeft,
              child: error != null
                  ? Padding(
                      padding: const EdgeInsets.only(top: Space.sm, left: Space.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(CupertinoIcons.exclamationmark_circle_fill, size: 15, color: errorColor),
                          ),
                          const SizedBox(width: 6),
                          Expanded(child: Text(error, style: NTType.footnote.copyWith(color: errorColor))),
                        ],
                      ),
                    )
                  : widget.helper != null
                      ? Padding(padding: const EdgeInsets.only(top: Space.sm, left: Space.xs), child: widget.helper)
                      : const SizedBox(width: double.infinity),
            ),
          ],
        );
      },
    );
  }
}
