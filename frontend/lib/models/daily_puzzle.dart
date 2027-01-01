import 'economy_setting.dart';

/// Uygulamada ekranı olan oyunlar, listedeki sırasıyla.
enum Game {
  sudoku('sudoku'),
  sudokuMini('sudoku_mini'),
  queensguard('queensguard');

  const Game(this.code);

  /// Veritabanındaki oyun kodu.
  final String code;
}

enum Difficulty {
  easy('Kolay'),
  medium('Orta'),
  hard('Zor'),
  expert('Uzman');

  const Difficulty(this.label);

  final String label;
}

/// Bir oyunun günlük bulmacası. Çözümü istemciye gelmez.
sealed class DailyPuzzle {
  const DailyPuzzle({
    required this.id,
    required this.gameName,
    required this.date,
    required this.difficulty,
  });

  factory DailyPuzzle.fromJson(
    Game game,
    String gameName,
    Map<String, dynamic> json,
  ) {
    final id = json['id'] as String;
    final date = json['puzzle_date'] as String;
    final difficulty = Difficulty.values.byName(json['difficulty'] as String);
    final data = json['puzzle_data'] as Map<String, dynamic>;
    return switch (game) {
      Game.sudoku || Game.sudokuMini => SudokuPuzzle(
        id: id,
        gameName: gameName,
        date: date,
        difficulty: difficulty,
        givens: List<int>.from(data['givens'] as List),
      ),
      Game.queensguard => QueensguardPuzzle(
        id: id,
        gameName: gameName,
        date: date,
        difficulty: difficulty,
        size: data['size'] as int,
        regions: List<int>.from(data['regions'] as List),
      ),
    };
  }

  /// [DailyPuzzle.fromJson]'ın beklediği sütunlar.
  static const columns = 'id, puzzle_date, difficulty, puzzle_data';

  final String id;
  final String gameName;

  /// Türkiye'deki günü, `YYYY-AA-GG`.
  final String date;
  final Difficulty difficulty;
}

/// Sudoku ya da Mini Sudoku.
class SudokuPuzzle extends DailyPuzzle {
  const SudokuPuzzle({
    required super.id,
    required super.gameName,
    required super.date,
    required super.difficulty,
    required this.givens,
  });

  /// Tahtanın verilen rakamları, satır satır; 0 boştur.
  final List<int> givens;
}

class QueensguardPuzzle extends DailyPuzzle {
  const QueensguardPuzzle({
    required super.id,
    required super.gameName,
    required super.date,
    required super.difficulty,
    required this.size,
    required this.regions,
  });

  /// Tahtanın bir kenarındaki kare sayısı, 5–12.
  final int size;

  /// Karelerin bölge etiketleri, satır satır.
  final List<int> regions;
}

/// Etkin bir oyunun bugünkü durumu.
class TodayGame {
  const TodayGame({
    required this.game,
    required this.name,
    required this.puzzle,
    required this.solved,
  });

  final Game game;
  final String name;

  /// Bugünün dosyası alınamadıysa `null`.
  final DailyPuzzle? puzzle;
  final bool solved;
}

/// Bugünün etkin oyunları.
class TodayGames {
  const TodayGames({required this.games, required this.rewardedCount});

  final List<TodayGame> games;

  /// Bugün ödül alınan bulmacaların sayısı.
  final int rewardedCount;

  /// Sıradaki bulmacadan alınacak kredi; [settings], ekonomi ayarlarıdır. Günün
  /// ödül sınırı dolduysa 0'dır.
  int nextReward(Map<String, int> settings) =>
      rewardedCount < settings[EconomySetting.dailyGameRewardLimit.key]!
      ? settings[EconomySetting.gameReward.key]!
      : 0;
}
