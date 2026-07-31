import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:flutter/material.dart';

import '../../config/config.dart';

class CustomDatePickerField extends StatefulWidget {
  final String hintText;
  final IconData? icon;
  final BuildContext context;
  final ValueChanged<DateTime>? onChanged;
  final TextStyle hintStyle;
  final Color backgroundColor;
  final String? label;
  final double width;
  final double height;
  final bool? isRequired;
  final bool? enabled;
  final String? Function(String?)? validator;
  final TextEditingController? controller;

  const CustomDatePickerField({
    super.key,
    required this.hintText,
    required this.context,
    this.icon,
    this.onChanged,
    this.hintStyle = AppTextStyles.inputTextStyle,
    this.backgroundColor = AppColors.whiteColor400,
    this.enabled = true,
    this.label,
    this.width = double.infinity,
    this.height = 48.0,
    this.isRequired = false,
    this.validator,
    this.controller,
  });

  @override
  State<CustomDatePickerField> createState() => _CustomDatePickerFieldState();
}

class _CustomDatePickerFieldState extends State<CustomDatePickerField> {
  DateTime? _selectedDate;

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: widget.context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2101),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.primaryColor,
              ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        widget.onChanged?.call(picked);
        widget.controller?.text = Helper.formatDate(picked);
      });
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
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
            GestureDetector(
              onTap: widget.enabled == false ? null : _selectDate,
              child: AbsorbPointer(
                child: TextFormField(
                  controller: widget.controller,
                  validator: widget.validator,
                  enabled: widget.enabled,
                  style: AppTextStyles.inputTextStyle.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: widget.hintText,
                    hintStyle: widget.hintStyle.copyWith(
                      color: AppColors.grey600,
                      fontSize: 13,
                    ),
                    errorStyle: AppTextStyles.inputTextStyle.copyWith(
                      color: AppColors.danger,
                      fontSize: 10,
                    ),
                    prefixIcon: widget.icon != null
                        ? Icon(widget.icon, color: AppColors.primaryColor)
                        : null,
                    suffixIcon: const Icon(
                      Icons.calendar_today_rounded,
                      color: AppColors.primaryColor,
                      size: 20,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    enabledBorder: _border(AppColors.borderGrey),
                    disabledBorder: _border(AppColors.borderGrey),
                    focusedBorder: _border(AppColors.primaryColor, width: 1.4),
                    errorBorder: _border(AppColors.danger),
                    focusedErrorBorder: _border(AppColors.danger, width: 1.4),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
}
