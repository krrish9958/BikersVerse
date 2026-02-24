import 'package:flutter_application_1/data/models/community.dart';
import 'package:flutter_application_1/data/models/garage_bike.dart';
import 'package:flutter_application_1/data/models/ride_item.dart';
import 'package:flutter_application_1/data/models/rider_profile.dart';

abstract class HomeRepository {
  String heroTitle();
  String heroSubtitle();
  String upcomingRideTitle();
  String upcomingRideMeta();
  List<Community> trendingCommunities();
}

abstract class GroupsRepository {
  List<String> discoverTags();
  List<Community> popularGroups();
}

abstract class RidesRepository {
  List<RideItem> rideRequests();
}

abstract class ProfileRepository {
  RiderProfile profile();
  List<GarageBike> garage();
}

class MockHomeRepository implements HomeRepository {
  const MockHomeRepository();

  @override
  String heroTitle() => 'Find riders. Build your crew.';

  @override
  String heroSubtitle() =>
      'A clean base UI for your biker social app with monochrome glass cards and reusable sections.';

  @override
  String upcomingRideTitle() => 'City Loop - Sunrise Sprint';

  @override
  String upcomingRideMeta() => '12 riders joined • 38 km • Medium pace';

  @override
  List<Community> trendingCommunities() => const [
        Community(
          id: 'c1',
          name: 'Royal Enfield Night Riders',
          membersLabel: '1.9k members',
        ),
        Community(
          id: 'c2',
          name: 'Weekend Touring Crew',
          membersLabel: '860 members',
        ),
      ];
}

class MockGroupsRepository implements GroupsRepository {
  const MockGroupsRepository();

  @override
  List<String> discoverTags() => const ['City Riders', 'Touring', 'KTM', 'Weekend'];

  @override
  List<Community> popularGroups() => const [
        Community(id: 'g1', name: 'Sunday Highway Club', membersLabel: '2.4k members'),
        Community(id: 'g2', name: 'Royal Enfield Touring Unit', membersLabel: '1.2k members'),
        Community(id: 'g3', name: 'NCR Night Riders', membersLabel: '940 members'),
      ];
}

class MockRidesRepository implements RidesRepository {
  const MockRidesRepository();

  @override
  List<RideItem> rideRequests() => const [
        RideItem(id: 'r1', title: 'Sunrise Loop', meta: 'Tomorrow • 6:00 AM • 24 km'),
        RideItem(id: 'r2', title: 'Hills Sprint', meta: 'Sat • 5:30 AM • 62 km'),
      ];
}

class MockProfileRepository implements ProfileRepository {
  const MockProfileRepository();

  @override
  RiderProfile profile() => const RiderProfile(
        name: 'Aryan Rider',
        locationStyle: 'Delhi • Touring',
        ridesCount: 38,
        groupsCount: 12,
        postsCount: 47,
      );

  @override
  List<GarageBike> garage() => const [
        GarageBike(
          id: 'b1',
          name: 'Royal Enfield Interceptor 650',
          meta: '2022 • Touring setup',
        ),
        GarageBike(
          id: 'b2',
          name: 'KTM Duke 390',
          meta: '2021 • City + weekend rides',
        ),
      ];
}
