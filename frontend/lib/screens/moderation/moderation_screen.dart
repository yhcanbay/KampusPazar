import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../models/report_group.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/list_item.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/reload_on_return.dart';
import 'dispute_review_screen.dart';
import 'report_review_screen.dart';

/// SCR-023: moderatör ve adminin kararını bekleyen şikâyetler ve itirazlar.
class ModerationScreen extends StatefulWidget {
  const ModerationScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<ModerationScreen> createState() => _ModerationScreenState();
}

/// Bir sekmenin listesi ve satır sayısı.
class _Tab<T> {
  final list = GlobalKey<PagedListState<T>>();

  /// Liste ilk kez gelene kadar `null`.
  int? count;

  /// Gönderilen okumaların sayısı; yalnız sonuncusu [count]'u belirler.
  int requests = 0;
}

class _ModerationScreenState extends State<ModerationScreen>
    with ReloadOnReturn {
  final _reports = _Tab<ReportGroup>();
  final _disputes = _Tab<Booking>();
  bool _showsDisputes = false;

  @override
  Future<void> reload() async {
    await Future.wait([
      ?_reports.list.currentState?.reload(),
      ?_disputes.list.currentState?.reload(),
    ]);
  }

  Future<List<T>> _load<T>(_Tab<T> tab, Future<List<T>> rows) async {
    final request = ++tab.requests;
    final items = await rows;
    if (mounted && request == tab.requests) {
      setState(() => tab.count = items.length);
    }
    return items;
  }

  void _open(Widget screen) => unawaited(
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
  );

  @override
  Widget build(BuildContext context) {
    final moderation = widget.services.moderation;
    return PageScaffold.list(
      title: 'Şikâyetler ve itirazlar',
      body: Column(
        children: [
          _segmentSection(),
          Expanded(
            child: IndexedStack(
              index: _showsDisputes ? 1 : 0,
              sizing: StackFit.expand,
              children: [
                PagedList<ReportGroup>(
                  key: _reports.list,
                  load: (_) => _load(_reports, moderation.fetchOpenReports()),
                  pageSize: null,
                  idOf: (report) => (report.targetType, report.targetId),
                  empty: _empty('Bekleyen şikâyet yok.'),
                  itemBuilder: _reportItem,
                ),
                PagedList<Booking>(
                  key: _disputes.list,
                  load: (_) => _load(_disputes, moderation.fetchDisputes()),
                  pageSize: null,
                  idOf: (booking) => booking.id,
                  empty: _empty('Bekleyen itiraz yok.'),
                  itemBuilder: _disputeItem,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// İki sekme; liste kayarken yerinde kalır.
  Widget _segmentSection() => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(
        bottom: BorderSide(color: AppColors.navBorder, width: AppSize.line),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.md,
      ),
      child: AppSegment<bool>(
        options: [
          SelectOption(value: false, label: _label('Şikâyetler', _reports)),
          SelectOption(value: true, label: _label('İtirazlar', _disputes)),
        ],
        value: _showsDisputes,
        onChanged: (showsDisputes) =>
            setState(() => _showsDisputes = showsDisputes),
      ),
    ),
  );

  static String _label(String name, _Tab<Object> tab) =>
      tab.count == null ? name : '$name (${tab.count})';

  static Widget _empty(String text) => MarginRow.empty(
    child: EmptyView(icon: Icons.flag_outlined, text: text),
  );

  Widget _reportItem(BuildContext context, ReportGroup report, int index) =>
      MarginRow(
        date: report.firstReportedAt,
        now: widget.now,
        child: ListItem(
          title: '${report.targetType.label}: ${report.title}',
          lines: [
            [for (final reason in report.reasons) reason.label].join(', '),
            if (report.count > 1) '${report.count} şikâyet',
          ],
          trailing: const Icon(
            Icons.chevron_right,
            color: AppColors.textSecondary,
          ),
          centersTrailing: true,
          divider: index > 0,
          onTap: () => _open(
            ReportReviewScreen(
              services: widget.services,
              state: widget.state,
              targetType: report.targetType,
              targetId: report.targetId,
              now: widget.now,
            ),
          ),
        ),
      );

  Widget _disputeItem(BuildContext context, Booking booking, int index) =>
      MarginRow(
        date: booking.statusChangedAt,
        now: widget.now,
        child: ListItem(
          title: booking.listingTitle,
          lines: [
            'Yardım alan: ${booking.buyer.fullName}',
            'Yardım eden: ${booking.seller.fullName}',
          ],
          trailing: CreditCircle(booking.price),
          centersTrailing: true,
          divider: index > 0,
          onTap: () => _open(
            DisputeReviewScreen(
              services: widget.services,
              bookingId: booking.id,
              now: widget.now,
            ),
          ),
        ),
      );
}
