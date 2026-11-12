/// A Meta Quest headset signed in with this account.
/// Written by the Unity app at `users/{uid}/devices/{deviceId}`.
class VrDevice {
  final String id;
  final String name;
  final String? appVersion;
  final DateTime? lastSyncAt;
  final int pendingUploads;

  const VrDevice({
    required this.id,
    required this.name,
    this.appVersion,
    this.lastSyncAt,
    this.pendingUploads = 0,
  });

  bool isOnline(Duration window, {DateTime? now}) =>
      lastSyncAt != null &&
      (now ?? DateTime.now()).difference(lastSyncAt!) <= window;

  Map<String, dynamic> toMap() => {
        'name': name,
        'appVersion': appVersion,
        'lastSyncAt': lastSyncAt,
        'pendingUploads': pendingUploads,
      };

  factory VrDevice.fromMap(String id, Map<String, dynamic> m) => VrDevice(
        id: id,
        name: m['name'] as String? ?? 'Meta Quest',
        appVersion: m['appVersion'] as String?,
        lastSyncAt: m['lastSyncAt'] as DateTime?,
        pendingUploads: (m['pendingUploads'] as num?)?.toInt() ?? 0,
      );
}
