import 'dart:math';

import 'puzzle_board.dart';

/// Karedeki işaret; dokundukça sırayla değişir. Saklanan tahtada sırası yazar.
enum QueensguardMark {
  empty('boş'),
  cross('çarpı'),
  crown('taç');

  const QueensguardMark(this.label);

  /// Ekran okuyucudaki adı.
  final String label;
}

/// Queensguard tahtası ile kuralları.
///
/// Karenin sırası: satır × boyut + sütun.
class QueensguardBoard implements PuzzleBoard {
  QueensguardBoard({required this.size, required this.regions})
    : cells = List.filled(size * size, QueensguardMark.empty);

  /// Yarım kalan tahta; [toJson]'ın yazdığı biçimden okunur.
  QueensguardBoard.fromJson({
    required this.size,
    required this.regions,
    required Map<String, dynamic> json,
  }) : cells = [
         for (final mark in json['cells'] as List)
           QueensguardMark.values[mark as int],
       ];

  /// Bölgeler bu kadar tonla boyanır.
  static const int toneCount = 4;

  /// Tahtanın bir kenarındaki kare sayısı.
  final int size;

  /// Karelerin bölge etiketleri.
  final List<int> regions;

  final List<QueensguardMark> cells;

  /// Bölge etiketleri, artan sırada.
  late final List<int> _labels = regions.toSet().toList()..sort();

  /// Etiketlerin [_labels] sırasıyla tonları.
  late final List<int> _tones = _colorRegions();

  /// Karenin bölgesinin 1'den başlayan numarası.
  int regionNumber(int index) => _labels.indexOf(regions[index]) + 1;

  /// Karenin bölgesinin tonu, 0 ile [toneCount] − 1 arası.
  int tone(int index) => _tones[regionNumber(index) - 1];

  /// Karenin işaretini değiştirir: boş, çarpı, taç, boş. Taçların dizilişi
  /// değiştiyse `true` döner.
  bool tap(int index) {
    final old = cells[index];
    cells[index] =
        QueensguardMark.values[(old.index + 1) % QueensguardMark.values.length];
    return old != QueensguardMark.empty;
  }

  void clear() => cells.fillRange(0, cells.length, QueensguardMark.empty);

  List<int> get _crowns => [
    for (final (index, mark) in cells.indexed)
      if (mark == QueensguardMark.crown) index,
  ];

  /// Kurala uymayan taçların kareleri.
  Set<int> get conflicts {
    final crowns = _crowns;
    return {
      for (final a in crowns)
        if (crowns.any((b) => a != b && _isConflict(a, b))) a,
    };
  }

  /// İki taç aynı satırda, sütunda ya da bölgede mi, yoksa yan yana mı?
  bool _isConflict(int a, int b) {
    final rows = (a ~/ size - b ~/ size).abs();
    final columns = (a % size - b % size).abs();
    return rows == 0 ||
        columns == 0 ||
        regions[a] == regions[b] ||
        max(rows, columns) == 1;
  }

  @override
  bool get isStarted => cells.any((mark) => mark != QueensguardMark.empty);

  @override
  bool get canSubmit => _crowns.length == size && conflicts.isEmpty;

  /// Satır satır taçların sütunları.
  @override
  List<int> get solution => [for (final crown in _crowns) crown % size];

  @override
  Map<String, Object?> toJson() => {
    'cells': [for (final mark in cells) mark.index],
  };

  /// Komşu bölgeler farklı tonda olacak ilk dizi. Böyle bir dizi yoksa her
  /// bölge, kendinden önceki komşularında en az kullanılan tonu alır.
  List<int> _colorRegions() {
    final neighbors = _earlierNeighbors();
    final tones = <int>[];
    if (_fill(tones, neighbors)) return tones;

    tones.clear();
    for (final earlier in neighbors) {
      final uses = List.filled(toneCount, 0);
      for (final region in earlier) {
        uses[tones[region]]++;
      }
      tones.add(uses.indexOf(uses.reduce(min)));
    }
    return tones;
  }

  /// [tones]'u sıradaki bölgeden başlayarak tamamlar; olmuyorsa eski hâline
  /// getirip `false` döner.
  bool _fill(List<int> tones, List<Set<int>> neighbors) {
    if (tones.length == neighbors.length) return true;
    final earlier = neighbors[tones.length];
    for (var tone = 0; tone < toneCount; tone++) {
      if (earlier.any((region) => tones[region] == tone)) continue;
      tones.add(tone);
      if (_fill(tones, neighbors)) return true;
      tones.removeLast();
    }
    return false;
  }

  /// Her bölgenin, kenarı ortak olan ve sırası kendinden önce gelen komşuları.
  List<Set<int>> _earlierNeighbors() {
    final neighbors = [for (final _ in _labels) <int>{}];
    void connect(int a, int b) {
      final first = regionNumber(a) - 1;
      final second = regionNumber(b) - 1;
      if (first != second) {
        neighbors[max(first, second)].add(min(first, second));
      }
    }

    for (var index = 0; index < regions.length; index++) {
      if (index % size < size - 1) connect(index, index + 1);
      if (index + size < regions.length) connect(index, index + size);
    }
    return neighbors;
  }
}
