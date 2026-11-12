/// An achievement (milestone). Definitions live in AchievementService; only
/// the unlock record is stored at `users/{uid}/achievements/{id}`.
class Achievement {
  final String id;
  final String title;
  final String description;

  /// Icon key resolved by the UI (see widgets/goals/milestone_badge.dart).
  final String icon;
  final DateTime? earnedOn;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.earnedOn,
  });

  bool get isEarned => earnedOn != null;

  Achievement earned(DateTime on) => Achievement(
      id: id, title: title, description: description, icon: icon, earnedOn: on);
}

/// Kept for backwards compatibility with the original mock repository API.
typedef Milestone = Achievement;
