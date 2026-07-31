import 'package:constructionflutter/app/config/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../config/app_colors.dart';

class CustomDropdown extends StatefulWidget {
  final List<String> options;
  final List<String>? ids;
  final Function(String)? onChanged;
  final Color? backgroundColor;
  final String? label;
  final RxString? hint;
  final double? width;

  const CustomDropdown({
    required this.options,
    required this.hint,
    this.ids,
    super.key,
    this.label,
    this.onChanged,
    this.backgroundColor = AppColors.whiteColor400,
    this.width,
  });

  @override
  State<CustomDropdown> createState() => _CustomDropdownState();
}

class _CustomDropdownState extends State<CustomDropdown> {
  String? selectedId;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.width ?? MediaQuery.of(context).size.width,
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
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderGrey),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  hint: Obx(
                    () => Text(
                      widget.hint?.value ?? 'Selectionner',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.customDropDownStyle.copyWith(
                        fontSize: 13,
                        color: AppColors.grey600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  elevation: 4,
                  isExpanded: true,
                  menuMaxHeight: 300,
                  value: selectedId,
                  onChanged: (String? newValue) {
                    if (newValue == null) return;

                    setState(() {
                      selectedId = newValue;
                    });

                    widget.onChanged?.call(newValue);
                  },
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primaryColor,
                  ),
                  itemHeight: 50,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  items: widget.options.asMap().entries.map((entry) {
                    final id =
                        widget.ids != null && entry.key < widget.ids!.length
                            ? widget.ids![entry.key]
                            : entry.value;
                    final value = entry.value;
                    return DropdownMenuItem<String>(
                      value: id,
                      child: Text(
                        value,
                        style: AppTextStyles.customDropDownStyle.copyWith(
                          fontSize: 13,
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      );
}
