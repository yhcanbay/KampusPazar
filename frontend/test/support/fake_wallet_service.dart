import 'package:kampusmentor/models/ledger_entry.dart';
import 'package:kampusmentor/services/wallet_service.dart';

import 'fake_calls.dart';

/// Ağa bağlanmayan [WalletService].
class FakeWalletService with FakeCalls implements WalletService {
  int balance = 240;
  int held = 0;

  /// Verilmemiş bonusun tutarı.
  int signupBonus = 50;
  List<LedgerEntry> entries = [];

  @override
  Future<int> fetchBalance() async {
    // Yanıt, isteğin gönderildiği andaki bakiyedir.
    final balance = this.balance;
    await record('fetchBalance');
    return balance;
  }

  @override
  Future<int> claimSignupBonus() async {
    await record('claimSignupBonus');
    return signupBonus;
  }

  @override
  Future<int> fetchHeldAmount() async {
    await record('fetchHeldAmount');
    return held;
  }

  @override
  Future<List<LedgerEntry>> fetchLedger(int offset) async {
    await record('fetchLedger', '$offset');
    return entries.skip(offset).take(20).toList();
  }
}
