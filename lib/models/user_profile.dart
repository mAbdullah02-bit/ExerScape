/// User profile and lifetime stats
class UserProfile {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String avatarInitials;
  final int totalRides;
  final double totalDistanceKm;
  final double totalActiveHours;
  final bool vrDeviceConnected;
  final String vrDeviceName;

  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.avatarInitials,
    required this.totalRides,
    required this.totalDistanceKm,
    required this.totalActiveHours,
    required this.vrDeviceConnected,
    required this.vrDeviceName,
  });

  String get fullName => '$firstName $lastName';
  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 17) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }
}
