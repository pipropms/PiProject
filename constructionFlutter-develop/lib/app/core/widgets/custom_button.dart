import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';

import '../../config/app_colors.dart';
import '../../config/app_raduis.dart';
import '../../config/app_text_styles.dart';

class CustomButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String title;
  final Color? color;
  final bool? hasBorder;
  final double? width;
  final double? height;
  final BorderSide borderSide;
  final BorderRadius borderRadius;
  final IconData? icon;
  final RxBool isLoading;

  CustomButton({
    required this.onPressed,
    required this.title,
    super.key,
    this.color,
    this.width = double.infinity,
    this.height = 52,
    this.borderSide = const BorderSide(),
    this.borderRadius =
        const BorderRadius.all(Radius.circular(AppBorderRadius.large)),
    this.icon,
    RxBool? isLoading,
    this.hasBorder = false,
  }) : isLoading = isLoading ?? false.obs;

  @override
  Widget build(BuildContext context) => Obx(
        () {
          final bool outlined = hasBorder ?? false;
          final Color buttonColor = color ?? AppColors.primaryColor;
          final Color contentColor =
              outlined ? AppColors.primaryColor : AppColors.white;

          return Container(
            width: width ?? MediaQuery.of(context).size.width,
            height: height ?? 52,
            decoration: BoxDecoration(
              color: buttonColor,
              borderRadius: borderRadius,
              border:
                  outlined ? Border.all(color: AppColors.primaryColor) : null,
              boxShadow: outlined
                  ? null
                  : [
                      BoxShadow(
                        color: AppColors.primaryColor.withOpacity(0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onPressed,
                borderRadius: borderRadius,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: isLoading.value
                        ? [_buildLoadingIndicator()]
                        : [
                            if (icon != null)
                              Icon(
                                icon,
                                color: contentColor,
                                size: 18,
                              ),
                            if (icon != null) const SizedBox(width: 8.0),
                            Flexible(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.textStyleButton.copyWith(
                                  color: contentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _buildLoadingIndicator() => const Center(
        child: SpinKitFadingCircle(
          color: Colors.white,
          size: 20.0,
        ),
      );
}
