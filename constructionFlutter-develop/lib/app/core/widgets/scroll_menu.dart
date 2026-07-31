import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../config/app_colors.dart';
import '../../config/app_text_styles.dart';

/// A widget that displays a horizontal scrollable menu with selectable items.
class MenuScrollWidget extends StatelessWidget {
  /// Callback to notify the parent widget when a menu item is selected.
  final Function(int) onItemSelected;

  /// List of menu item labels.
  final List<String> menuItems;

  /// Reactive index to track the selected menu item.
  final RxInt selectedIndex = 0.obs;

  MenuScrollWidget({
    required this.onItemSelected, required this.menuItems, super.key,
  });

  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: menuItems.asMap().entries.map((entry) {
          final index = entry.key;
          return Expanded(
            child: Obx(
              () => MenuOption(
                optionName: menuItems[index],
                isSelected: selectedIndex.value == index,
                onTap: () {
                  selectedIndex.value = index;
                  onItemSelected(index);
                },
              ),
            ),
          );
        }).toList(),
      ),
    );
}

/// A widget that represents an individual selectable menu option.
class MenuOption extends StatelessWidget {
  /// The label for the menu option.
  final String optionName;

  /// Callback to handle tap interactions.
  final VoidCallback onTap;

  /// Whether the menu option is currently selected.
  final bool isSelected;

  const MenuOption({
    required this.optionName, required this.onTap, required this.isSelected, super.key,
  });

  @override
  Widget build(BuildContext context) {
    // Determine background and text colors based on the selection state.
    final Color backgroundColor =
        isSelected ? AppColors.primaryColor : Colors.transparent;
    final Color textColor = isSelected ? AppColors.white : AppColors.grey700;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        width: double.infinity,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              optionName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.navMenuStyle.copyWith(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
