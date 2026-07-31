import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';

import '../../config/config.dart';
import '../core.dart';

class CustomStepper extends StatefulWidget {
  final List<CustomStepWidget> steps;
  final VoidCallback? onFinish;
  final RxBool isLoading;
  final bool isFinishEnabled;

  const CustomStepper({
    required this.steps,
    required this.isLoading,
    super.key,
    this.onFinish,
    this.isFinishEnabled = true,
  });

  @override
  State<CustomStepper> createState() => _CustomStepperState();
}

class _CustomStepperState extends State<CustomStepper> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  void _goNext() {
    final isValid =
        widget.steps[_currentIndex].formKey?.currentState?.validate() ?? true;
    if (!isValid) return;

    if (_currentIndex == widget.steps.length - 1) {
      if (!widget.isLoading.value && widget.onFinish != null && widget.isFinishEnabled) {
        widget.onFinish!();
      }
      return;
    }

    setState(() => _currentIndex++);
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _goBack() {
    if (_currentIndex == 0) return;
    setState(() => _currentIndex--);
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isFirstStep = _currentIndex == 0;
    final isLastStep = _currentIndex == widget.steps.length - 1;
    final isFinishDisabled = isLastStep && !widget.isFinishEnabled;

    return Material(
      color: Colors.white,
      child: SizedBox(
        height: screenHeight,
        width: screenWidth,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 6.0),
          child: Column(
            children: [
              // ── Step Content ──────────────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.steps.length,
                  itemBuilder: (context, index) => widget.steps[index],
                ),
              ),

              // ── Navigation Buttons ────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
  children: [
    if (!isFirstStep) ...[
      SizedBox(
        width: 40,
        height: 40,
        child: ElevatedButton(
          onPressed: _goBack,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(AppBorderRadius.small),
              ),
            ),
            padding: EdgeInsets.zero,
          ),
          child: const Icon(
            Icons.arrow_back,
            color: Colors.white,
          ),
        ),
      ),
      const SizedBox(width: 12),
    ],

    Expanded(
      child: SizedBox(
        height: 40,
        child: ElevatedButton(
          onPressed: isFinishDisabled ? null : _goNext,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(AppBorderRadius.small),
              ),
            ),
          ),
          child: Obx(
            () => widget.isLoading.value
                ? const SpinKitFadingCircle(
                    color: Colors.white,
                    size: 20.0,
                  )
                : const Text(
                    'Créer',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.textStyleButton,
                  ),
          ),
        ),
      ),
    ),
  ],
)
              ),
            ],
          ),
        ),
      ),
    );
  }
}
