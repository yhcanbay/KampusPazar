import 'package:flutter/material.dart';

import '../theme/app_sizes.dart';
import 'paper_background.dart';
import 'top_bar.dart';

/// CMP-PAGE-SCAFFOLD: üst çubuk, kareli zemin, içerik ve altta sabit düğmeler.
class PageScaffold extends StatelessWidget {
  /// Form ve detay ekranları: içerik kenar boşluklarıyla kaydırılır.
  /// [onRefresh] verilirse içerik aşağı çekilince çağrılır.
  const PageScaffold({
    super.key,
    this.title,
    this.actions = const [],
    required this.body,
    this.bottom = const [],
    this.floatingButton,
    this.onRefresh,
  }) : onTitleTap = null,
       _bodyScrollsItself = false;

  /// Liste ekranları: [body] kendi kayar ve kendi boşluklarını verir.
  const PageScaffold.list({
    super.key,
    this.title,
    this.onTitleTap,
    this.actions = const [],
    required this.body,
    this.bottom = const [],
    this.floatingButton,
  }) : onRefresh = null,
       _bodyScrollsItself = true;

  /// Boşsa üst çubuk çizilmez.
  final String? title;

  /// Verilirse üst çubuktaki başlık dokunulabilir.
  final VoidCallback? onTitleTap;
  final List<Widget> actions;
  final Widget body;

  /// Ekranın altında sabit duran düğmeler; alt alta dizilir.
  final List<Widget> bottom;
  final Widget? floatingButton;
  final Future<void> Function()? onRefresh;
  final bool _bodyScrollsItself;

  @override
  Widget build(BuildContext context) {
    final title = this.title ?? '';
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    Widget content = _bodyScrollsItself ? body : _scrollingBody();
    // Kenar çizgisi satırın altına taşarak iner; içerik alanından çıkmaz.
    content = ClipRect(child: content);

    return PaperBackground(
      child: Scaffold(
        backgroundColor: const Color(0x00000000),
        floatingActionButton: floatingButton,
        body: title.isEmpty
            ? SafeArea(bottom: false, child: content)
            : Column(
                children: [
                  TopBar(
                    title: title,
                    onTitleTap: onTitleTap,
                    actions: actions,
                  ),
                  Expanded(
                    // Scaffold'un içeriğe verdiği değerler korunsun diye
                    // onun altındaki context kullanılır.
                    child: Builder(
                      builder: (context) => MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: content,
                      ),
                    ),
                  ),
                ],
              ),
        bottomNavigationBar: bottom.isEmpty
            ? null
            : Padding(
                // Klavye açılınca düğmeler klavyenin üstüne çıkar.
                padding: EdgeInsets.only(bottom: keyboard),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.sm,
                      children: bottom,
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _scrollingBody() {
    return Builder(
      builder: (context) {
        final scroll = SingleChildScrollView(
          physics: onRefresh == null
              ? null
              : const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(
            AppSpace.lg,
          ).add(EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
          child: body,
        );
        if (onRefresh == null) return scroll;
        return RefreshIndicator(
          elevation: 0,
          onRefresh: onRefresh!,
          child: scroll,
        );
      },
    );
  }
}
