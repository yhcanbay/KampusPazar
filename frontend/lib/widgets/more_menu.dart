import 'package:flutter/material.dart';

/// Üç nokta menüsü: seçeneklerin adı ve dokununca yapılan iş.
class MoreMenu extends StatelessWidget {
  const MoreMenu(this.items, {super.key});

  final Map<String, VoidCallback> items;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      icon: const Icon(Icons.more_vert),
      tooltip: 'Diğer seçenekler',
      position: PopupMenuPosition.under,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        for (final MapEntry(:key, :value) in items.entries)
          PopupMenuItem(value: value, child: Text(key)),
      ],
    );
  }
}
