import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/admin_stats.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/section_title.dart';

/// SCR-026: sistemin genel durumu ve kredi denetimi. Yalnız admin açar.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  static const _title = 'İstatistikler';

  /// İlk okuma bitene kadar `null`.
  AdminStats? _stats;
  AppException? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    // Simgeyle başlayan yenileme sürerken ekran aşağı da çekilebilir.
    if (_loading) return;
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final stats = await widget.services.admin.fetchStats();
      if (mounted) setState(() => _stats = stats);
    } on AppException catch (error) {
      if (!mounted) return;
      if (_stats == null) {
        setState(() => _error = error);
      } else {
        showError(context, error);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    if (stats == null) {
      return PageScaffold.list(
        title: _title,
        body: _error == null
            ? const LoadingView()
            : ErrorView(error: _error!, onRetry: _load),
      );
    }
    return PageScaffold(
      title: _title,
      actions: [_RefreshButton(loading: _loading, onPressed: _load)],
      onRefresh: _load,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Counts(stats),
          const SectionTitle('Krediler'),
          _Amounts({
            'Dolaşan': stats.circulating,
            'Emanette': stats.held,
            'Yakılan': stats.burned,
          }),
          const SectionTitle('Denetim'),
          _Amounts({
            'Üretilen − yakılan': stats.expected,
            'Dolaşan + emanette': stats.existing,
          }),
          const SizedBox(height: AppSpace.md),
          _AuditResult(stats.difference),
        ],
      ),
    );
  }
}

/// Yenile simgesi; sayılar okunurken yerinde dönen gösterge.
class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.loading, required this.onPressed});

  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox.square(
        dimension: AppSize.touch,
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Yenile',
      icon: const Icon(Icons.refresh),
    );
  }
}

/// İki sütunda dört sayı kutusu.
class _Counts extends StatelessWidget {
  const _Counts(this.stats);

  static const double _gap = 10;

  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: _gap,
      children: [
        for (final row in [
          [
            _CountBox(stats.userCount, 'kullanıcı'),
            _CountBox(stats.activeListingCount, 'yayındaki ilan'),
          ],
          [
            _CountBox(stats.completedBookingCount, 'tamamlanan iş'),
            _CountBox(stats.openReportCount, 'açık şikâyet'),
          ],
        ])
          // Adı alt satıra geçen kutunun yanındaki de onun boyunda olur.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [for (final box in row) Expanded(child: box)],
            ),
          ),
      ],
    );
  }
}

class _CountBox extends StatelessWidget {
  const _CountBox(this.count, this.name);

  final int count;
  final String name;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.divider, width: AppSize.line),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: AppText.title.copyWith(color: AppColors.primary),
              ),
              Text(
                name,
                style: AppText.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alt alta adlar ve sağlarında tutarlar.
class _Amounts extends StatelessWidget {
  const _Amounts(this.rows);

  static const _line = BorderSide(
    color: AppColors.divider,
    width: AppSize.line,
  );

  final Map<String, int> rows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(bottom: _line)),
      child: Column(
        children: [
          for (final MapEntry(key: name, value: amount) in rows.entries)
            MergeSemantics(
              child: DecoratedBox(
                decoration: const BoxDecoration(border: Border(top: _line)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    spacing: AppSpace.md,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: AppText.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        creditText(amount),
                        style: AppText.section.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Denetim eşitliği tutuyor mu, tutmuyorsa fark ne kadar?
class _AuditResult extends StatelessWidget {
  const _AuditResult(this.difference);

  final int difference;

  @override
  Widget build(BuildContext context) {
    final isEqual = difference == 0;
    final color = isEqual ? AppColors.primary : AppColors.error;
    return Row(
      spacing: AppSpace.sm,
      children: [
        Icon(
          isEqual ? Icons.check_circle_outline : Icons.error_outline,
          color: color,
        ),
        Expanded(
          child: Text(
            isEqual
                ? 'Krediler eşit'
                : 'Krediler eşit değil. Fark: ${creditText(difference.abs())}',
            style: AppText.section.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
