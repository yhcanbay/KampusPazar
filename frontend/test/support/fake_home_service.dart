import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/services/home_service.dart';

import 'fake_calls.dart';

/// Ağa bağlanmayan [HomeService].
class FakeHomeService with FakeCalls implements HomeService {
  List<Listing> requests = [];
  int helpedCount = 0;

  @override
  Future<List<Listing>> fetchDepartmentRequests(String departmentId) async {
    await record('fetchDepartmentRequests', departmentId);
    return [...requests];
  }

  @override
  Future<int> fetchHelpedThisWeek() async {
    await record('fetchHelpedThisWeek');
    return helpedCount;
  }
}
