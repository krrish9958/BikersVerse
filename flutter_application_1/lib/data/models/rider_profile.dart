class RiderProfile {
  const RiderProfile({
    required this.name,
    required this.locationStyle,
    required this.ridesCount,
    required this.groupsCount,
    required this.postsCount,
  });

  final String name;
  final String locationStyle;
  final int ridesCount;
  final int groupsCount;
  final int postsCount;
}
