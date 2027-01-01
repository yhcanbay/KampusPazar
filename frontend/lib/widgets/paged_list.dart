import 'package:flutter/material.dart';

import '../services/app_exception.dart';
import '../theme/app_sizes.dart';
import 'app_message.dart';
import 'error_view.dart';
import 'loading_view.dart';
import 'secondary_button.dart';

/// UX-008: sona yaklaşınca sonraki sayfayı kendisi yükleyen liste.
///
/// Ekran, listeyi `GlobalKey<PagedListState<T>>` ile yenileyebilir.
class PagedList<T> extends StatefulWidget {
  const PagedList({
    super.key,
    required this.load,
    this.loadAfter,
    required this.idOf,
    required this.itemBuilder,
    required this.empty,
    this.header,
    this.endSpace = AppSpace.lg,
    this.pageSize = 20,
  });

  /// [offset]. satırdan başlayan sayfayı getirir.
  final Future<List<T>> Function(int offset) load;

  /// Verilirse sonraki sayfalar satır sayısıyla değil, listedeki son satırla
  /// istenir.
  final Future<List<T>> Function(T last)? loadAfter;

  /// Satırın kimliği; aynı kimlik iki kez gösterilmez.
  final Object Function(T item) idOf;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Hiç satır yoksa görünür.
  final Widget empty;

  /// Listenin üstünde, onunla birlikte kayan bölüm. Her durumda görünür.
  final Widget? header;

  /// Son satırın altındaki boşluk. Listenin üstünde yüzen düğme varsa
  /// [floatingButtonSpace] verilir.
  final double endSpace;

  /// Sayfadaki satır sayısı; boşsa [load] bütün satırları birden getirir.
  final int? pageSize;

  /// Yüzen düğmenin son satırı örtmediği boşluk.
  static const double floatingButtonSpace = 80;

  @override
  State<PagedList<T>> createState() => PagedListState<T>();
}

class PagedListState<T> extends State<PagedList<T>> {
  /// Sona bu kadar kala sonraki sayfa yüklenir.
  static const double _threshold = 300;

  final _controller = ScrollController();
  final _items = <T>[];
  final _ids = <Object>{};

  /// Sunucudan gelen satır sayısı; elenen tekrarlar da sayılır.
  int _offset = 0;
  bool _hasMore = false;

  /// İlk sayfa en az bir kez geldi mi?
  bool _loaded = false;
  AppException? _error;
  bool _loadingMore = false;
  bool _moreFailed = false;

  /// Yenileme başlayınca artar; eski isteklerin yanıtı böylece atılır.
  int _generation = 0;
  bool _reloading = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_loadMoreIfNeeded);
    reload();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// İlk sayfayı yeniden yükler. Sürerken eski satırlar ekranda kalır.
  Future<void> reload() async {
    final generation = ++_generation;
    _reloading = true;
    try {
      final page = await widget.load(0);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.clear();
        _ids.clear();
        _offset = 0;
        _loaded = true;
        _error = null;
        _finishReload();
        _append(page);
      });
    } on AppException catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _finishReload();
        if (!_loaded) _error = error;
      });
      if (_loaded) showError(context, error);
    }
    _checkAfterFrame();
  }

  /// Sunucudan silinen satırı listeden çıkarır. Süren istek eski sıraya göre
  /// gönderilmiş olabileceği için yenisi istenir.
  void remove(Object id) {
    final index = _items.indexWhere((item) => widget.idOf(item) == id);
    if (index < 0) return;
    setState(() {
      _items.removeAt(index);
      _offset--;
      if (_loadingMore) {
        _generation++;
        _loadingMore = false;
      }
    });
    if (_reloading) {
      reload();
    } else {
      _checkAfterFrame();
    }
  }

  void _finishReload() {
    _reloading = false;
    _loadingMore = false;
    _moreFailed = false;
  }

  void _append(List<T> page) {
    _offset += page.length;
    final pageSize = widget.pageSize;
    _hasMore = pageSize != null && page.length >= pageSize;
    for (final item in page) {
      if (_ids.add(widget.idOf(item))) _items.add(item);
    }
  }

  void _loadMoreIfNeeded() {
    if (!_hasMore || _loadingMore || _moreFailed || _reloading) return;
    if (!_controller.hasClients) return;
    final position = _controller.position;
    if (position.hasContentDimensions && position.extentAfter < _threshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    final generation = _generation;
    setState(() {
      _loadingMore = true;
      _moreFailed = false;
    });
    try {
      final loadAfter = widget.loadAfter;
      final page = await (loadAfter == null
          ? widget.load(_offset)
          : loadAfter(_items.last));
      if (!mounted || generation != _generation) return;
      setState(() {
        _loadingMore = false;
        _append(page);
      });
      _checkAfterFrame();
    } on AppException {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loadingMore = false;
        _moreFailed = true;
      });
    }
  }

  /// Gelen satırlar ekranı doldurmadıysa sonraki sayfa da istenir.
  void _checkAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMoreIfNeeded();
    });
  }

  void _retryFirst() {
    setState(() => _error = null);
    reload();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      elevation: 0,
      onRefresh: reload,
      child: CustomScrollView(
        controller: _controller,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (widget.header != null) SliverToBoxAdapter(child: widget.header),
          if (!_loaded)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _error == null
                  ? const LoadingView()
                  : ErrorView(error: _error!, onRetry: _retryFirst),
            )
          else if (_items.isEmpty)
            SliverToBoxAdapter(child: widget.empty)
          else ...[
            SliverList.builder(
              itemCount: _items.length,
              itemBuilder: (context, index) => KeyedSubtree(
                key: ValueKey(widget.idOf(_items[index])),
                child: widget.itemBuilder(context, _items[index], index),
              ),
            ),
            if (_loadingMore || _moreFailed)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpace.lg),
                  child: Center(
                    child: _loadingMore
                        ? const CircularProgressIndicator()
                        : SecondaryButton(
                            label: 'Tekrar dene',
                            onPressed: _loadMore,
                          ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: widget.endSpace + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
