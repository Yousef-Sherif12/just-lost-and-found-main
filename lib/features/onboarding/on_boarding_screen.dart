import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:just_lost_and_found/services/theme_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:just_lost_and_found/features/auth/create_account_screen.dart';
import 'package:just_lost_and_found/features/onboarding/widgets/onboarding_bottom_sheet.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  void _completeOnboarding(BuildContext context) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    await prefs.setBool('seenOnboarding', true);
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const CreateAccountScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> onboardingData = [
      {
        "title": "onboarding_screen.title_1".tr(),
        "subtitle": "onboarding_screen.subtitle_1".tr(),
        "image": "assets/images/onboarding1.jpeg",
      },
      {
        "title": "onboarding_screen.title_2".tr(),
        "subtitle": "onboarding_screen.subtitle_2".tr(),
        "image": "assets/images/onboarding2.jpeg",
      },
      {
        "title": "onboarding_screen.title_3".tr(),
        "subtitle": "onboarding_screen.subtitle_3".tr(),
        "image": "assets/images/onboarding3.jpeg",
      },
    ];

    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      // backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.62,
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemCount: onboardingData.length,
              itemBuilder: (context, index) {
                return Image.asset(
                  onboardingData[index]["image"]!,
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                );
              },
            ),
          ),

          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: OnboardingBottomSheet(
              title: onboardingData[_currentPage]["title"]!,
              subtitle: onboardingData[_currentPage]["subtitle"]!,
              currentPage: _currentPage,
              totalPages: onboardingData.length,
              onBack: () {
                _pageController.previousPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              onNext: () {
                if (_currentPage == onboardingData.length - 1) {
                  _completeOnboarding(context);
                } else {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                }
              },
            ),
          ),

          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: TextButton(
                  onPressed: () {
                    _completeOnboarding(context);
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    "onboarding_screen.skip_button".tr(),
                    style: TextStyle(
                      color: ThemeManager.primaryBlue,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
