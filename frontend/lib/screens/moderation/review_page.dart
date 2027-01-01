import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/app_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/reload_on_return.dart';

/// SCR-024: şikâyet ve itiraz incelemesinin ortak davranışı. Kayıt bu arada
/// karara bağlandıysa listeye dönülür.
mixin ReviewPage<W extends StatefulWidget, D extends Object>
    on ReloadOnReturn<W> {
  static const title = 'İnceleme';

  D? _details;
  AppException? _error;

  /// Gönderilen okumaların sayısı; yalnız sonuncusunun yanıtı gösterilir.
  int _requests = 0;
  bool _isSaving = false;

  /// Karar kaydediliyor mu?
  bool get isSaving => _isSaving;

  /// İncelenen kaydı okur; karara bağlanmışsa `null` döner.
  Future<D?> fetch();

  /// Yeni okunan bilgiler gösterilmeden önce çağrılır.
  void onLoaded(D details) {}

  Widget buildPage(D details);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Karar kaydedilirken okunmaz; kaydedilen karar başkasınınki sanılırdı.
  @override
  Future<void> reload() async {
    if (!_isSaving) await _load();
  }

  Future<void> _load() async {
    final request = ++_requests;
    try {
      final details = await fetch();
      if (!mounted || request != _requests) return;
      if (details == null) {
        _close(
          () =>
              showError(context, const AppException(AppErrorCode.stateChanged)),
        );
        return;
      }
      setState(() {
        onLoaded(details);
        _details = details;
        _error = null;
      });
    } on AppException catch (error) {
      if (!mounted || request != _requests) return;
      if (_details == null) {
        setState(() => _error = error);
      } else {
        showError(context, error);
      }
    }
  }

  /// Sonucu bildirip listeye döner. Üstünde pencere ya da başka ekran varken
  /// kapanmaz; ekrana dönülünce ya da karar kaydedilince yeniden denetlenir.
  void _close(void Function() report) {
    if (!ModalRoute.of(context)!.isCurrent) return;
    report();
    Navigator.pop(context);
  }

  /// Kararı [call] ile kaydeder ve listeye döner.
  Future<void> save(Future<void> Function() call) async {
    setState(() => _isSaving = true);
    // Yoldaki okuma, kaydedilen kararı başkasınınki sanmasın.
    _requests++;
    try {
      await call();
      if (mounted) _close(() => showMessage(context, 'Karar kaydedildi.'));
      return;
    } on AppException catch (error) {
      if (!mounted) return;
      showError(context, error);
      if (error.code == AppErrorCode.stateChanged) await _load();
    }
    if (mounted) setState(() => _isSaving = false);
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    if (details != null) return buildPage(details);
    return PageScaffold.list(
      title: title,
      body: _error == null
          ? const LoadingView()
          : ErrorView(error: _error!, onRetry: _retry),
    );
  }
}

/// İnceleme ekranının üst çubuğun altındaki başlığı.
class ReviewTitle extends StatelessWidget {
  const ReviewTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: AppText.title.copyWith(color: AppColors.primary),
      ),
    );
  }
}
