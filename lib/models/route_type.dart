/// Virtual environment category. Must match the Unity VR app.
enum RouteType {
  mountain('Mountain'),
  forest('Forest'),
  road('Road'),
  city('City');

  const RouteType(this.label);
  final String label;

  String get wire => name;

  static RouteType fromWire(Object? value) => RouteType.values
      .firstWhere((r) => r.name == value, orElse: () => RouteType.road);
}

/// A selectable route in the VR app. The catalog is shared with Unity so both
/// apps agree on ids and names (see docs/DATA_CONTRACT.md).
class VrRoute {
  final String id;
  final String name;
  final RouteType type;

  const VrRoute(this.id, this.name, this.type);

  static const List<VrRoute> catalog = [
    VrRoute('alpine_valley', 'Alpine Valley', RouteType.mountain),
    VrRoute('summit_climb', 'Summit Climb', RouteType.mountain),
    VrRoute('forest_trail', 'Forest Trail', RouteType.forest),
    VrRoute('countryside_road', 'Countryside Road', RouteType.road),
    VrRoute('coastal_highway', 'Coastal Highway', RouteType.road),
    VrRoute('city_circuit', 'City Circuit', RouteType.city),
  ];

  static VrRoute? byId(String id) {
    for (final r in catalog) {
      if (r.id == id) return r;
    }
    return null;
  }
}
