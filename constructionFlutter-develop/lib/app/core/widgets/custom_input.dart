import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_colors.dart';
import '../../config/app_text_styles.dart';

class CustomInputField extends StatefulWidget {
  final String? hintText;
  final IconData? icon;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final bool obscureText;
  final TextStyle hintStyle;
  final Color backgroundColor;
  final String? suffixText;
  final IconData? suffixIcon;
  final String? label;
  final double width;
  final double height;
  final bool? isRequired;
  final bool isNumber;
  final List<TextInputFormatter>? textInputFormatter;
  final bool? enabled;
  final String? Function(String?)? validator;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool isParagraph;

  const CustomInputField({
    this.hintText,
    super.key,
    this.icon,
    this.onChanged,
    this.controller,
    this.obscureText = false,
    this.hintStyle = AppTextStyles.inputTextStyle,
    this.backgroundColor = AppColors.whiteColor400,
    this.textInputFormatter,
    this.enabled = true,
    this.suffixText,
    this.suffixIcon,
    this.label,
    this.height = 48.0,
    this.width = double.infinity,
    this.isRequired = false,
    this.isNumber = false,
    this.validator,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.isParagraph = false,
  });

  @override
  State<CustomInputField> createState() => _CustomInputFieldState();
}

class _CustomInputFieldState extends State<CustomInputField> {
  bool _isPasswordVisible = false;

  void _togglePasswordVisibility() {
    setState(() {
      _isPasswordVisible = !_isPasswordVisible;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.enabled ?? true;

    return SizedBox(
      width: widget.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!,
              style: AppTextStyles.inputTextStyle.copyWith(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
          ],
          TextFormField(
            keyboardType: widget.keyboardType ??
                (widget.isNumber
                    ? TextInputType.number
                    : (widget.isParagraph
                        ? TextInputType.multiline
                        : TextInputType.text)),
            textInputAction: widget.isParagraph
                ? TextInputAction.newline
                : widget.textInputAction,
            validator: widget.validator,
            focusNode: widget.focusNode,
            textAlignVertical: widget.isParagraph
                ? TextAlignVertical.top
                : TextAlignVertical.center,
            controller: widget.controller,
            onChanged: widget.onChanged,
            obscureText: widget.obscureText && !_isPasswordVisible,
            inputFormatters: widget.textInputFormatter ?? [],
            enabled: isEnabled,
            maxLines: widget.isParagraph ? null : 1,
            minLines: widget.isParagraph ? 4 : 1,
            scrollPhysics: const BouncingScrollPhysics(),
            style: AppTextStyles.inputTextStyle.copyWith(
              color: isEnabled ? AppColors.ink : AppColors.grey700,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: isEnabled ? Colors.white : AppColors.grey100,
              hintText: widget.hintText,
              hintStyle: widget.hintStyle.copyWith(
                color: AppColors.grey600,
                fontSize: 13,
              ),
              errorStyle: AppTextStyles.inputTextStyle.copyWith(
                color: AppColors.danger,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
              prefixIcon: widget.icon != null
                  ? Icon(widget.icon, color: AppColors.primaryColor, size: 20)
                  : null,
              suffixIcon: _buildSuffixIcon(),
              suffixText: widget.obscureText ? null : widget.suffixText,
              suffixStyle: AppTextStyles.inputTextStyle.copyWith(
                color: AppColors.grey700,
                fontWeight: FontWeight.w600,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: _border(AppColors.borderGrey),
              disabledBorder: _border(AppColors.borderGrey),
              focusedBorder: _border(AppColors.primaryColor, width: 1.4),
              errorBorder: _border(AppColors.danger),
              focusedErrorBorder: _border(AppColors.danger, width: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildSuffixIcon() {
    if (widget.obscureText) {
      return IconButton(
        icon: Icon(
          _isPasswordVisible
              ? Icons.visibility_rounded
              : Icons.visibility_off_rounded,
          color: AppColors.grey600,
          size: 20,
        ),
        onPressed: _togglePasswordVisibility,
      );
    }

    if (widget.suffixIcon != null) {
      return Icon(
        widget.suffixIcon,
        color: AppColors.grey600,
        size: 20,
      );
    }

    return null;
  }

  OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
}
