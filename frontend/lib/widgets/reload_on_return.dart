import 'package:flutter/material.dart';

/// Ekranların açılıp kapanmasını izler; `MaterialApp.navigatorObservers`'a
/// eklenir. Alttan açılan pencereler ekran sayılmaz.
final RouteObserver<PageRoute<dynamic>> screenObserver =
    RouteObserver<PageRoute<dynamic>>();

/// UX-008: ekrana başka ekrandan geri dönülünce ve ekran bir sekmeyse o sekme
/// seçilince [reload] çağırır. İlk yüklemeyi ekran kendisi başlatır.
mixin ReloadOnReturn<W extends StatefulWidget> on State<W>
    implements RouteAware {
  PageRoute<dynamic>? _route;
  bool? _visible;

  Future<void> reload();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _route) {
      screenObserver.unsubscribe(this);
      screenObserver.subscribe(this, route);
      _route = route;
    }

    // Seçili olmayan sekme görünmez (IndexedStack).
    final visible = Visibility.of(context);
    if (_visible == false && visible) _reloadAfterFrame();
    _visible = visible;
  }

  @override
  void dispose() {
    screenObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    // Görünmeyen sekme, seçilince yenilenir.
    if (_visible ?? true) _reloadAfterFrame();
  }

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}

  void _reloadAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reload();
    });
  }
}
