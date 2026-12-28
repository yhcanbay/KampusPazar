import 'package:kampusmentor/services/economy_service.dart';

import 'fake_calls.dart';

/// Ağa bağlanmayan [EconomyService].
class FakeEconomyService with FakeCalls implements EconomyService {
  Map<String, int> settings = {
    'signup_bonus': 50,
    'game_reward': 2,
    'daily_game_reward_limit': 3,
    'streak_days': 7,
    'streak_bonus': 50,
    'platform_fee_percent': 10,
    'auto_complete_hours': 48,
  };

  @override
  Future<Map<String, int>> fetchSettings() async {
    await record('fetchSettings');
    return {...settings};
  }

  @override
  Future<void> updateSetting(String key, int value) async {
    await record('updateSetting', '$key|$value');
    settings[key] = value;
  }
}
