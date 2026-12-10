import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../providers/theme_provider.dart';

class AppTextInput extends StatefulWidget {
  final String label;
  final String placeholder;
  final IconData? icon;
  final bool secureTextEntry;
  final TextInputType keyboardType;
  final bool multiline;
  final String value;
  final ValueChanged<String> onChanged;
  final TextCapitalization capitalization;
  final int? maxLength;

  const AppTextInput({
    Key? key,
    required this.label,
    required this.placeholder,
    this.icon,
    this.secureTextEntry = false,
    this.keyboardType = TextInputType.text,
    this.multiline = false,
    required this.value,
    required this.onChanged,
    this.capitalization = TextCapitalization.none,
    this.maxLength,
  }) : super(key: key);

  @override
  State<AppTextInput> createState() => _AppTextInputState();
}

class _AppTextInputState extends State<AppTextInput> {
  late TextEditingController _controller;
  bool _obscureText = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _obscureText = widget.secureTextEntry;
  }

  @override
  void didUpdateWidget(covariant AppTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.text = widget.value;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            widget.label.toUpperCase(),
            style: TextStyle(
              color: colors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: colors.border),
          ),
          child: TextField(
            controller: _controller,
            obscureText: _obscureText,
            keyboardType: widget.keyboardType,
            maxLines: widget.multiline ? 4 : 1,
            minLines: widget.multiline ? 3 : 1,
            textCapitalization: widget.capitalization,
            maxLength: widget.maxLength,
            style: TextStyle(color: colors.text, fontSize: 15),
            onChanged: widget.onChanged,
            decoration: InputDecoration(
              hintText: widget.placeholder,
              counterText: '',
              hintStyle: TextStyle(color: colors.textMuted.withOpacity(0.5)),
              prefixIcon: widget.icon != null
                  ? Icon(widget.icon, color: colors.primary, size: 20)
                  : null,
              suffixIcon: widget.secureTextEntry
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                      child: Icon(
                        _obscureText ? LucideIcons.eye : LucideIcons.eye_off,
                        color: colors.textMuted,
                        size: 20,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
