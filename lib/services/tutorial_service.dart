import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TutorialType { onboarding, user, admin }

class TutorialService {
  static final TutorialService _instance = TutorialService._internal();
  factory TutorialService() => _instance;
  TutorialService._internal();

  final ValueNotifier<int> currentStep = ValueNotifier<int>(-1);
  final ValueNotifier<bool> isEnabled = ValueNotifier<bool>(false);
  TutorialType currentType = TutorialType.onboarding;

  Future<void> startOnboardingTutorial() async {
    currentType = TutorialType.onboarding;
    isEnabled.value = true;
    currentStep.value = 1;
  }

  Future<void> startUserTutorial() async {
    currentType = TutorialType.user;
    isEnabled.value = true;
    currentStep.value = 20;
  }

  Future<void> startAdminTutorial() async {
    currentType = TutorialType.admin;
    isEnabled.value = true;
    currentStep.value = 30;
  }

  void nextStep() {
    currentStep.value++;
    
    // Onboarding tutorial end
    if (currentType == TutorialType.onboarding && currentStep.value > 5) {
      endTutorial();
    }
    // User tutorial end
    if (currentType == TutorialType.user && currentStep.value > 26) {
      endTutorial();
    }
    // Admin tutorial end
    if (currentType == TutorialType.admin && currentStep.value > 35) {
      endTutorial();
    }
  }

  void endTutorial() {
    isEnabled.value = false;
    currentStep.value = -1;
  }

  Future<bool> isFirstTimeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool('tutorial_onboarding_shown') ?? false);
  }

  Future<void> setOnboardingShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_onboarding_shown', true);
  }

  Future<bool> isFirstTimeUser() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool('tutorial_user_shown') ?? false);
  }

  Future<void> setUserPromptShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_user_shown', true);
  }

  Future<bool> isFirstTimeAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool('tutorial_admin_shown') ?? false);
  }

  Future<void> setAdminPromptShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_admin_shown', true);
  }
}

final tutorialService = TutorialService();
