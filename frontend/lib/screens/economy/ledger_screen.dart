import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/ledger_entry.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/list_item.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/reload_on_return.dart';
import '../bookings/booking_detail_screen.dart';

/// SCR-020: kredi hareketleri.
class LedgerScreen extends StatefulWidget {
  const LedgerScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> with ReloadOnReturn {
  final _list = GlobalKey<PagedListState<LedgerEntry>>();

  /// Emanette bekleyen kredi.
  int _held = 0;

  /// İlk sayfayla birlikte bakiyeyi ve emanetteki krediyi de okur; böylece
  /// "Tekrar dene" ve aşağı çekme üçünü birden yeniler.
  Future<List<LedgerEntry>> _load(int offset) async {
    final wallet = widget.services.wallet;
    if (offset > 0) return wallet.fetchLedger(offset);

    AppException? balanceError;
    late int held;
    late List<LedgerEntry> entries;
    await Future.wait([
      widget.state.refreshBalance().then((error) => balanceError = error),
      wallet.fetchHeldAmount().then((amount) => held = amount),
      wallet.fetchLedger(0).then((page) => entries = page),
    ]);
    // Eski bakiye biliniyorsa yenilenememesi hata sayılmaz.
    if (balanceError != null && widget.state.balance == null) {
      throw balanceError!;
    }
    if (mounted) setState(() => _held = held);
    return entries;
  }

  @override
  Future<void> reload() async => _list.currentState?.reload();

  void _openBooking(String id) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailScreen(
          services: widget.services,
          state: widget.state,
          bookingId: id,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'Kredi hareketleri',
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final balance = widget.state.balance;
          return PagedList<LedgerEntry>(
            key: _list,
            load: _load,
            idOf: (entry) => entry.id,
            header: balance == null
                ? null
                : MarginRow.empty(
                    child: _Balance(balance: balance, held: _held),
                  ),
            empty: const MarginRow.empty(
              child: EmptyView(
                icon: Icons.receipt_long_outlined,
                text: 'Henüz kredi hareketin yok.',
              ),
            ),
            itemBuilder: (context, entry, index) => MarginRow(
              date: entry.createdAt,
              now: widget.now,
              child: ListItem(
                title: _title(entry.type),
                lines: _lines(entry),
                trailing: _Amount(entry),
                divider: index > 0,
                onTap: switch (entry.bookingId) {
                  final id? => () => _openBooking(id),
                  null => null,
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

String _title(LedgerType type) => switch (type) {
  LedgerType.signupBonus => 'Hoş geldin bonusu',
  LedgerType.gameReward => 'Günün bulmacası',
  LedgerType.streakBonus => 'Seri bonusu',
  LedgerType.escrowHold => 'Emanete alındı',
  LedgerType.escrowRelease => 'Yardım karşılığı',
  LedgerType.escrowRefund => 'İade',
  LedgerType.adminAdjust => 'Yönetici düzeltmesi',
};

List<String> _lines(LedgerEntry entry) => switch (entry.type) {
  LedgerType.signupBonus => const [],
  LedgerType.streakBonus || LedgerType.adminAdjust => [?entry.note],
  LedgerType.gameReward ||
  LedgerType.escrowHold ||
  LedgerType.escrowRefund => [?entry.relatedName],
  LedgerType.escrowRelease => [
    ?entry.relatedName,
    if (entry.feeAmount > 0) '${creditText(entry.feeAmount)} kesinti',
  ],
};

/// Bakiye ve emanette bekleyen kredi.
class _Balance extends StatelessWidget {
  const _Balance({required this.balance, required this.held});

  final int balance;
  final int held;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.md, bottom: AppSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: AppText.body.copyWith(color: AppColors.primary),
              children: [
                TextSpan(text: '$balance', style: AppText.display),
                const TextSpan(text: ' kredi'),
              ],
            ),
          ),
          if (held > 0)
            Text(
              '${creditText(held)} emanette bekliyor',
              style: AppText.secondary.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}

/// İmzalı tutar ve altında hareketten sonraki bakiye.
class _Amount extends StatelessWidget {
  const _Amount(this.entry);

  final LedgerEntry entry;

  @override
  Widget build(BuildContext context) {
    final added = entry.amount > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 2,
      children: [
        Text(
          added ? '+${entry.amount}' : '\u2212${-entry.amount}',
          style: AppText.item.copyWith(
            color: added ? AppColors.primary : AppColors.text,
          ),
        ),
        Text(
          '${entry.balanceAfter}',
          style: AppText.note.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
