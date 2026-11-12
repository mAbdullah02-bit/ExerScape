/// User-facing strings used in more than one place.
class AppStrings {
  AppStrings._();

  static const String appName = 'ExerScape';
  static const String tagline = 'VR cycling fitness companion';

  // Navigation
  static const String navHome = 'Home';
  static const String navHistory = 'History';
  static const String navAnalytics = 'Analytics';
  static const String navGoals = 'Goals';
  static const String navProfile = 'Profile';

  // Auth
  static const String signIn = 'Sign in';
  static const String signUp = 'Sign up';
  static const String createAccount = 'Create account';
  static const String email = 'Email';
  static const String password = 'Password';
  static const String emailHint = 'you@example.com';
  static const String invalidEmail = 'Enter a valid email address';
  static const String passwordTooShort = 'Use at least 6 characters';
  static const String requiredField = 'This field is required';

  // Empty states
  static const String noSessionsTitle = 'No rides yet';
  static const String noSessionsBody =
      'Finish a ride on your Meta Quest with this account and it will appear here automatically.';
  static const String noSessionsFiltered = 'No sessions match this filter';

  // Generic
  static const String save = 'Save';
  static const String cancel = 'Cancel';
  static const String delete = 'Delete';
  static const String seeAll = 'See all';
  static const String retry = 'Retry';
  static const String somethingWentWrong = 'Something went wrong';
  static const String notAvailable = '--';
}
