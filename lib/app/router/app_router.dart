import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/add_memory/presentation/screens/add_memory_screen.dart';
import '../../features/album_people/presentation/screens/album_people_screen.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/friends/presentation/screens/friends_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/lore_studio/presentation/screens/lore_studio_screen.dart';
import '../../features/memory_detail/presentation/screens/memory_detail_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/time_capsule/presentation/screens/time_capsule_screen.dart';
import '../../features/timeline/presentation/screens/timeline_screen.dart';
import 'shell_scaffold.dart';

/// Route path constants agar tidak ada string literal tersebar di fitur.
abstract final class RoutePaths {
  static const login = '/login';
  static const home = '/home';
  static const timeline = '/timeline';
  static const addMemory = '/add-memory';
  static const loreStudio = '/lore-studio';
  static const memoryDetail = '/memory/:id';
  static const albumPeople = '/albums';
  static const friends = '/friends';
  static const editProfile = '/profile/edit';
  static const timeCapsule = '/time-capsule';
  static const settings = '/settings';

  static String memoryDetailPath(String id) => '/memory/$id';
}

/// Router aplikasi — me-refresh redirect saat status login berubah.
class AppRouterNotifier extends ChangeNotifier {
  AppRouterNotifier(this._ref) {
    // Dengarkan perubahan auth → beri tahu GoRouter untuk re-evaluate redirect.
    _ref.listen<AsyncValue<AuthUser?>>(authStateProvider, (_, _) {
      notifyListeners();
    });
  }

  final Ref _ref;

  bool get isLoggedIn => _ref.read(authStateProvider).valueOrNull != null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = AppRouterNotifier(ref);
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: RoutePaths.login,
    refreshListenable: notifier,
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == RoutePaths.login;
      if (!notifier.isLoggedIn && !loggingIn) return RoutePaths.login;
      if (notifier.isLoggedIn && loggingIn) return RoutePaths.home;
      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => ShellScaffold(child: child),
        routes: [
          GoRoute(
            path: RoutePaths.home,
            name: 'home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: RoutePaths.timeline,
            name: 'timeline',
            builder: (context, state) => const TimelineScreen(),
          ),
          GoRoute(
            path: RoutePaths.albumPeople,
            name: 'albumPeople',
            builder: (context, state) => const AlbumPeopleScreen(),
          ),
          GoRoute(
            path: RoutePaths.friends,
            name: 'friends',
            builder: (context, state) => const FriendsScreen(),
          ),
          GoRoute(
            path: RoutePaths.settings,
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.editProfile,
        name: 'editProfile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RoutePaths.addMemory,
        name: 'addMemory',
        builder: (context, state) => const AddMemoryScreen(),
      ),
      GoRoute(
        path: RoutePaths.loreStudio,
        name: 'loreStudio',
        builder: (context, state) => const LoreStudioScreen(),
      ),
      GoRoute(
        path: RoutePaths.memoryDetail,
        name: 'memoryDetail',
        builder: (context, state) =>
            MemoryDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.timeCapsule,
        name: 'timeCapsule',
        builder: (context, state) => const TimeCapsuleScreen(),
      ),
    ],
  );
});
