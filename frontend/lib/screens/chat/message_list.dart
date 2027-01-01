import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../models/message.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/format.dart';
import '../../widgets/secondary_button.dart';
import 'message_source.dart';

/// Sohbetin, günlere ayrılmış mesaj listesi. Yeni mesaj, kullanıcı listenin
/// sonundaysa görünür kalır; yukarıda eski mesajları okuyorsa okuduğu yer
/// oynamaz.
class MessageList extends StatefulWidget {
  const MessageList({
    super.key,
    required this.messages,
    required this.itemBuilder,
    this.now = DateTime.now,
  });

  final MessageSource messages;
  final Widget Function(Message message) itemBuilder;
  final Clock now;

  @override
  State<MessageList> createState() => MessageListState();
}

class MessageListState extends State<MessageList> {
  /// Mesajların arası ve listenin üst ve alt boşluğu.
  static const double _gap = 10;
  static const double _edge = 14;

  /// Başa bu kadar kala önceki mesajlar yüklenir.
  static const double _loadThreshold = 300;

  /// Listenin sonuna en çok bu kadar uzaktaki kullanıcı sonda sayılır.
  static const double _endTolerance = 48;

  /// Liste alttan yukarı dizilir ve sıfır noktası bu bölümün altıdır. Kullanıcı
  /// yukarıdayken gelen mesajlar bu noktanın altına eklenir; üstü yerinde kalır.
  final _center = GlobalKey();
  final _controller = ScrollController();

  /// [_center] bölümünün en yeni mesajı; boşsa bütün mesajlar o bölümdedir.
  String? _anchorId;

  /// En son çizilen listenin en yeni mesajı.
  String? _newestId;

  MessageSource get _messages => widget.messages;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_loadOlderIfNeeded);
    _loadOlderAfterFrame();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isAtEnd {
    if (!_controller.hasClients) return true;
    final position = _controller.position;
    return position.pixels <= position.minScrollExtent + _endTolerance;
  }

  /// Mesajlar değişince çağrılır. [toEnd] ise her durumda listenin sonuna
  /// gidilir.
  void update({bool toEnd = false}) {
    setState(() {
      if (toEnd || _isAtEnd) {
        _anchorId = null;
        if (_controller.hasClients) _controller.jumpTo(0);
      } else if (_anchorId == null) {
        _anchorId = _newestId;
        // Alt boşluğun bir bölümü sıfır noktasının altına geçer.
        _controller.position.correctBy(_gap - _edge);
      }
    });
    _loadOlderAfterFrame();
  }

  /// Gelen mesajlar ekranı doldurmadıysa önceki sayfa da istenir.
  void _loadOlderAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadOlderIfNeeded();
    });
  }

  void _loadOlderIfNeeded() {
    if (_messages.olderFailed || !_controller.hasClients) return;
    final position = _controller.position;
    if (position.hasContentDimensions &&
        position.extentAfter < _loadThreshold) {
      _messages.loadOlder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _messages.items;
    _newestId = items.last.id;
    var split = items.length;
    if (_anchorId != null) {
      final anchor = items.indexWhere((message) => message.id == _anchorId);
      if (anchor >= 0) split = anchor + 1;
    }

    Widget item(int index) {
      final message = items[index];
      return KeyedSubtree(
        key: ValueKey(message.id),
        child: _withDay(message, index == 0 ? null : items[index - 1]),
      );
    }

    return CustomScrollView(
      controller: _controller,
      reverse: true,
      center: _center,
      slivers: [
        if (_anchorId != null) ...[
          const SliverToBoxAdapter(child: SizedBox(height: _edge - _gap)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
            sliver: SliverList.builder(
              itemCount: items.length - split,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: _gap),
                child: item(split + index),
              ),
            ),
          ),
        ],
        _SliverTopAligned(
          key: _center,
          child: SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.xl,
              _edge,
              AppSpace.xl,
              _anchorId == null ? _edge : _gap,
            ),
            sliver: SliverList.builder(
              // Son sıra, önceki mesajların göstergesidir.
              itemCount: split + 1,
              itemBuilder: (context, index) => index == split
                  ? _olderStatus()
                  : Padding(
                      padding: EdgeInsets.only(
                        top: index == split - 1 ? 0 : _gap,
                      ),
                      child: item(split - 1 - index),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  /// Mesaj ve, günün ilk mesajıysa, üstünde günü. [older], hemen önceki
  /// mesajdır.
  Widget _withDay(Message message, Message? older) {
    final now = widget.now();
    final day = dayText(message.createdAt, now: () => now);
    final startsDay =
        older == null || dayText(older.createdAt, now: () => now) != day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (startsDay)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Semantics(
              header: true,
              child: Text(
                day,
                textAlign: TextAlign.center,
                style: AppText.note.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
        widget.itemBuilder(message),
      ],
    );
  }

  Widget _olderStatus() {
    if (!_messages.isLoadingOlder && !_messages.olderFailed) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.lg),
      child: Center(
        child: _messages.isLoadingOlder
            ? const CircularProgressIndicator()
            : SecondaryButton(
                label: 'Tekrar dene',
                onPressed: _messages.loadOlder,
              ),
      ),
    );
  }
}

/// Alttan yukarı dizilen listede, ekranı doldurmayan içeriği üste yaslar.
class _SliverTopAligned extends SingleChildRenderObjectWidget {
  const _SliverTopAligned({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSliverTopAligned();
}

class _RenderSliverTopAligned extends RenderSliverEdgeInsetsPadding {
  EdgeInsets _padding = EdgeInsets.zero;

  @override
  EdgeInsets get resolvedPadding => _padding;

  @override
  void performLayout() {
    // İçeriğin boyu, altındaki boşluk hesaplanmadan önce ölçülür.
    child!.layout(constraints, parentUsesSize: true);
    final free =
        constraints.viewportMainAxisExtent - child!.geometry!.scrollExtent;
    _padding = EdgeInsets.only(bottom: max(0, free));
    super.performLayout();
  }
}
