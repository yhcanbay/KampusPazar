import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/format.dart';
import '../../widgets/list_item.dart';
import '../../widgets/margin_row.dart';

/// İlan listelerinin bir satırı: kenar notunda yayın tarihi, sağda kredi.
class ListingListItem extends StatelessWidget {
  const ListingListItem({
    super.key,
    required this.listing,
    this.lines,
    required this.divider,
    required this.onTap,
    this.now = DateTime.now,
  });

  final Listing listing;

  /// Başlığın altındaki satırlar; verilmezse türü, yapılış şekli ve sahibi.
  final List<String>? lines;

  /// Önceki satırla arasındaki çizgi; ilk satırda `false` verilir.
  final bool divider;
  final VoidCallback onTap;
  final Clock now;

  @override
  Widget build(BuildContext context) {
    final owner = listing.owner;
    return MarginRow(
      date: listing.createdAt,
      now: now,
      child: ListItem(
        title: listing.title,
        lines:
            lines ??
            [
              '${listing.type.label} · ${listing.deliveryMode.label}',
              owner.ratingCount == 0
                  ? owner.fullName
                  : '${owner.fullName} · ★ ${ratingText(owner.ratingAvg)}',
            ],
        trailing: CreditCircle(listing.price),
        divider: divider,
        onTap: onTap,
      ),
    );
  }
}
