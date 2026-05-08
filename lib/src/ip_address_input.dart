import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ─── Controller ───────────────────────────────────────────────────────────────

class IpAddressInputController {
  _IpAddressInputState? _state;

  void _attach(_IpAddressInputState state) => _state = state;
  void _detach() => _state = null;

  /// Limpa todos os campos.
  void clear() => _state?._clear();

  /// Define o valor completo. Ex: '192.168.0.1'.
  void setValue(String ip) => _state?._setValue(ip);

  /// Retorna o valor atual. Ex: '192.168.0.1'.
  String get value => _state?._getValue() ?? '';

  void dispose() => _detach();
}

// ─── Decoration ───────────────────────────────────────────────────────────────

class IpAddressInputDecoration {
  const IpAddressInputDecoration({
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.focusedBorderColor,
    this.unfocusedBorderColor,
    this.errorBorderColor,
    this.focusedBorderWidth = 2.0,
    this.unfocusedBorderWidth = 1.0,
  });

  final BorderRadius borderRadius;
  final Color? focusedBorderColor;
  final Color? unfocusedBorderColor;
  final Color? errorBorderColor;
  final double focusedBorderWidth;
  final double unfocusedBorderWidth;
}

// ─── Widget ───────────────────────────────────────────────────────────────────

class IpAddressInput extends StatefulWidget {
  const IpAddressInput({
    super.key,
    this.controller,
    this.initialValue,
    this.onChanged,
    this.onCompleted,
    this.label,
    this.enabled = true,
    this.decoration = const IpAddressInputDecoration(),
    this.textStyle,
    this.separatorStyle,
    this.separatorWidget,
    this.semanticsLabel,
    this.autofillHints,
    this.hasError = false,
  });

  final IpAddressInputController? controller;
  final String? initialValue;
  final ValueChanged<String>? onChanged;

  /// Chamado somente quando todos os 4 octetos estiverem preenchidos.
  final ValueChanged<String>? onCompleted;

  final String? label;
  final bool enabled;
  final IpAddressInputDecoration decoration;
  final TextStyle? textStyle;

  /// Estilo do separador '.'. Ignorado se [separatorWidget] for fornecido.
  final TextStyle? separatorStyle;

  /// Widget customizado para o separador (substitui o ponto '.').
  final Widget? separatorWidget;

  /// Label para leitores de tela (acessibilidade).
  final String? semanticsLabel;

  final Iterable<String>? autofillHints;

  /// Quando `true`, exibe a borda em estado de erro.
  final bool hasError;

  @override
  State<IpAddressInput> createState() => _IpAddressInputState();
}

class _IpAddressInputState extends State<IpAddressInput> {
  final _controllers = List.generate(4, (_) => TextEditingController());
  final _focusNodes = List.generate(4, (_) => FocusNode());
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
    _applyValue(widget.initialValue);

    for (var i = 0; i < 4; i++) {
      _focusNodes[i].addListener(_onFocusChange);
      final idx = i;
      _focusNodes[i].onKeyEvent = (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            _controllers[idx].text.isEmpty &&
            idx > 0) {
          _focusNodes[idx - 1].requestFocus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      };
    }
  }

  @override
  void didUpdateWidget(IpAddressInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.removeListener(_onFocusChange);
      f.dispose();
    }
    super.dispose();
  }

  void _applyValue(String? value) {
    if (value == null) return;
    final parts = value.split('.');
    for (var i = 0; i < 4 && i < parts.length; i++) {
      _controllers[i].text = parts[i];
    }
  }

  String _getValue() => _controllers.map((c) => c.text).join('.');

  void _clear() {
    for (final c in _controllers) {
      c.clear();
    }
    _notify();
  }

  void _setValue(String ip) {
    _applyValue(ip);
    _notify();
  }

  void _onFocusChange() {
    final focused = _focusNodes.any((f) => f.hasFocus);
    if (focused != _isFocused) setState(() => _isFocused = focused);
  }

  void _notify() {
    final current = _getValue();
    widget.onChanged?.call(current);
    final parts = current.split('.');
    if (parts.length == 4 && parts.every((p) => p.isNotEmpty)) {
      widget.onCompleted?.call(current);
    }
  }

  void _onChanged(int index, String value) {
    // Paste: valor contém '.' → distribui pelos campos a partir do index atual
    if (value.contains('.')) {
      final parts = value.split('.');
      for (var j = 0; j < parts.length && (index + j) < 4; j++) {
        final p = parts[j];
        _controllers[index + j].text = p.length > 3 ? p.substring(0, 3) : p;
      }
      final lastFilled = (index + parts.length - 1).clamp(0, 3);
      _focusNodes[lastFilled].requestFocus();
      _notify();
      return;
    }

    if (value.length == 3 && index < 3) {
      _focusNodes[index + 1].requestFocus();
    }
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final d = widget.decoration;

    final Color borderColor;
    if (widget.hasError) {
      borderColor = d.errorBorderColor ?? colorScheme.error;
    } else if (_isFocused) {
      borderColor = d.focusedBorderColor ?? colorScheme.primary;
    } else {
      borderColor = d.unfocusedBorderColor ?? colorScheme.outline;
    }

    final borderWidth =
        _isFocused ? d.focusedBorderWidth : d.unfocusedBorderWidth;

    final defaultTextStyle =
        TextStyle(fontSize: 16, color: colorScheme.onSurface);
    final defaultSeparatorStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: colorScheme.onSurface,
      height: 1,
    );

    return Semantics(
      label: widget.semanticsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 6),
          ],
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: d.borderRadius,
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (var i = 0; i < 4; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: widget.separatorWidget ??
                          Text('.',
                              style: widget.separatorStyle ??
                                  defaultSeparatorStyle),
                    ),
                  SizedBox(
                    width: 42,
                    child: TextField(
                      controller: _controllers[i],
                      focusNode: _focusNodes[i],
                      enabled: widget.enabled,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: widget.textStyle ?? defaultTextStyle,
                      autofillHints: widget.autofillHints,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                        hintText: '0',
                        hintStyle: TextStyle(
                          color: colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      // Permite dígitos e pontos para suporte a paste
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                        LengthLimitingTextInputFormatter(15),
                      ],
                      onChanged: (v) => _onChanged(i, v),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── FormField variant ────────────────────────────────────────────────────────

/// Variante do [IpAddressInput] compatível com [Form] e [FormField].
class IpAddressFormField extends FormField<String> {
  IpAddressFormField({
    super.key,
    IpAddressInputController? controller,
    String? initialValue,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onCompleted,
    String? label,
    super.enabled,
    IpAddressInputDecoration decoration = const IpAddressInputDecoration(),
    TextStyle? textStyle,
    TextStyle? separatorStyle,
    Widget? separatorWidget,
    String? semanticsLabel,
    Iterable<String>? autofillHints,
    super.validator,
    super.autovalidateMode,
    super.onSaved,
  }) : super(
          initialValue: initialValue ?? '',
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              IpAddressInput(
                controller: controller,
                initialValue: initialValue,
                onChanged: (v) {
                  field.didChange(v);
                  onChanged?.call(v);
                },
                onCompleted: onCompleted,
                label: label,
                enabled: enabled,
                decoration: decoration,
                textStyle: textStyle,
                separatorStyle: separatorStyle,
                separatorWidget: separatorWidget,
                semanticsLabel: semanticsLabel,
                autofillHints: autofillHints,
                hasError: field.hasError,
              ),
              if (field.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    field.errorText!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(field.context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        );
}
