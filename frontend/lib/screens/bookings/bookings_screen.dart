import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking_view.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/list_item.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/reload_on_return.dart';
import 'booking_detail_screen.dart';

/// Listenin bir satırı.
typedef _Row = ({
  BookingView view,

  /// Satır, bölümünün ilkiyse üstünde yazan başlık.
  String? heading,
});

/// SCR-011: kullanıcının süren ve biten işleri; Rezervasyon sekmesidir.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> with ReloadOnReturn {
  late final String _userId;

  bool _showsPast = false;

  /// Süren ile Geçmiş arasında geçilince yenilenir; liste baştan yüklenir.
  var _list = GlobalKey<PagedListState<_Row>>();

  @override
  void initState() {
    super.initState();
    _userId = widget.state.profile!.id;
  }

  @override
  Future<void> reload() async => _list.currentState?.reload();

  /// Önce sırası kullanıcıda olan işler, sonra ötekiler.
  Future<List<_Row>> _loadOngoing(int offset) async {
    final views = [
      for (final booking in await widget.services.bookings.fetchOngoing())
        BookingView(booking, _userId),
    ];
    return [
      for (final (heading, isMyTurn) in const [
        ('Sıra sende', true),
        ('Karşı taraf bekleniyor', false),
      ])
        for (final (index, view)
            in views.where((view) => view.isMyTurn == isMyTurn).indexed)
          (view: view, heading: index == 0 ? heading : null),
    ];
  }

  Future<List<_Row>> _loadPast(int offset) async => [
    for (final booking in await widget.services.bookings.fetchPast(offset))
      (view: BookingView(booking, _userId), heading: null),
  ];

  void _open(BookingView view) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailScreen(
          services: widget.services,
          state: widget.state,
          bookingId: view.booking.id,
          openReview: view.canReview,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'Rezervasyonlarım',
      actions: [
        NotificationBell(services: widget.services, state: widget.state),
      ],
      body: Column(
        children: [
          _segmentSection(),
          Expanded(
            child: PagedList<_Row>(
              key: _list,
              load: _showsPast ? _loadPast : _loadOngoing,
              pageSize: _showsPast ? 20 : null,
              idOf: (row) => row.view.booking.id,
              empty: MarginRow.empty(
                child: _showsPast
                    ? const EmptyView(
                        icon: Icons.handshake_outlined,
                        text: 'Henüz biten bir işin yok.',
                      )
                    : EmptyView(
                        icon: Icons.handshake_outlined,
                        text: 'Süren bir işin yok.',
                        actionLabel: 'İlanlara göz at',
                        onAction: () =>
                            widget.state.selectTab(AppState.listingsTab),
                      ),
              ),
              itemBuilder: (context, row, index) {
                final heading = row.heading;
                final item = _BookingListItem(
                  view: row.view,
                  divider: index > 0 && heading == null,
                  now: widget.now,
                  onTap: () => _open(row.view),
                );
                if (heading == null) return item;
                return Column(children: [_heading(heading), item]);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Süren / Geçmiş seçimi; liste kayarken yerinde kalır.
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
        options: const [
          SelectOption(value: false, label: 'Süren'),
          SelectOption(value: true, label: 'Geçmiş'),
        ],
        value: _showsPast,
        onChanged: (showsPast) => setState(() {
          _showsPast = showsPast;
          _list = GlobalKey();
        }),
      ),
    ),
  );

  Widget _heading(String text) => MarginRow.empty(
    child: Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          header: true,
          child: Text(
            text,
            style: AppText.section.copyWith(color: AppColors.text),
          ),
        ),
      ),
    ),
  );
}

/// Bir iş: kenar notunda durumun son değiştiği tarih, sağda kredisi.
class _BookingListItem extends StatelessWidget {
  const _BookingListItem({
    required this.view,
    required this.divider,
    required this.now,
    required this.onTap,
  });

  final BookingView view;

  /// Önceki satırla arasındaki çizgi.
  final bool divider;
  final Clock now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.w700);
    final booking = view.booking;
    return MarginRow(
      date: booking.statusChangedAt,
      now: now,
      child: ListItem(
        title: booking.listingTitle,
        lines: ['${view.other.fullName} · ${view.roleText}'],
        status: TextSpan(
          text: view.statusText,
          style: view.isMyTurn ? bold.copyWith(color: AppColors.text) : null,
          children: [
            if (view.canReview) ...const [
              TextSpan(text: ' · '),
              TextSpan(text: 'Değerlendir', style: bold),
            ],
          ],
        ),
        trailing: CreditCircle(booking.price),
        divider: divider,
        onTap: onTap,
      ),
    );
  }
}
