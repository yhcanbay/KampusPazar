import 'admin_service.dart';
import 'auth_service.dart';
import 'block_service.dart';
import 'booking_service.dart';
import 'chat_service.dart';
import 'economy_service.dart';
import 'favorite_service.dart';
import 'game_service.dart';
import 'home_service.dart';
import 'listing_service.dart';
import 'moderation_service.dart';
import 'notification_service.dart';
import 'pending_adjustment_store.dart';
import 'photo_service.dart';
import 'profile_service.dart';
import 'puzzle_store.dart';
import 'wallet_service.dart';

/// Bütün servislerin tek örneğini taşır; `main.dart`'ta bir kez kurulur.
class AppServices {
  const AppServices({
    required this.auth,
    required this.wallet,
    required this.economy,
    required this.profiles,
    required this.photos,
    required this.listings,
    required this.favorites,
    required this.bookings,
    required this.chat,
    required this.games,
    required this.notifications,
    required this.home,
    required this.moderation,
    required this.blocks,
    required this.admin,
    this.puzzles = const PuzzleStore(),
    this.pendingAdjustments = const PendingAdjustmentStore(),
  });

  final AuthService auth;
  final WalletService wallet;
  final EconomyService economy;
  final ProfileService profiles;
  final PhotoService photos;
  final ListingService listings;
  final FavoriteService favorites;
  final BookingService bookings;
  final ChatService chat;
  final GameService games;
  final NotificationService notifications;
  final HomeService home;
  final ModerationService moderation;
  final BlockService blocks;
  final AdminService admin;
  final PuzzleStore puzzles;
  final PendingAdjustmentStore pendingAdjustments;
}
