import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/arena/arena_home_screen.dart';
import '../../features/arena/arena_match_screen.dart';
import '../../features/auth/welcome_auth_screen.dart';
import '../../features/gameweek/gameweek_center_screen.dart';
import '../../features/gameweek/match_details_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/leagues/league_details_screen.dart';
import '../../features/leagues/leagues_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/players/player_comparison_screen.dart';
import '../../features/players/player_profile_screen.dart';
import '../../features/points/points_center_screen.dart';
import '../../features/profile/about_efl_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/privacy_policy_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/rules_screen.dart';
import '../../features/rewards/reward_details_screen.dart';
import '../../features/rewards/rewards_screen.dart';
import '../../features/regional/regional_wars_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/team/chips_screen.dart';
import '../../features/team/my_team_screen.dart';
import '../../features/transfers/transfer_history_screen.dart';
import '../../features/transfers/transfers_screen.dart';
import '../../features/xp/h2h_screen.dart';
import '../../features/xp/manager_profile_screen.dart';
import '../../features/xp/player_level_screen.dart';
import '../../features/xp/xp_leaderboards_screen.dart';
import '../../shared/widgets/efl_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (_, __) => const WelcomeAuthScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      // Main 5-tab persistent shell
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => EflShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/my-team', builder: (_, __) => const MyTeamScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/arena', builder: (_, __) => const ArenaHomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/gameweek', builder: (_, __) => const GameweekCenterScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
          ]),
        ],
      ),
      // Secondary full-screen routes
      GoRoute(
        path: '/transfers',
        builder: (_, __) => const TransfersScreen(),
      ),
      GoRoute(
        path: '/leagues',
        builder: (_, __) => const LeaguesScreen(),
      ),
      GoRoute(
        path: '/arena/match/:matchId',
        builder: (_, state) => ArenaMatchScreen(matchId: state.pathParameters['matchId']!),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, __) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/transfers/history',
        builder: (_, __) => const TransferHistoryScreen(),
      ),
      GoRoute(
        path: '/compare',
        builder: (_, state) => PlayerComparisonScreen(
          initialPlayerA: state.uri.queryParameters['a'],
        ),
      ),
      GoRoute(
        path: '/player/:id',
        builder: (_, state) => PlayerProfileScreen(playerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/gameweek',
        builder: (_, __) => const GameweekCenterScreen(),
      ),
      GoRoute(
        path: '/points',
        builder: (_, __) => const PointsCenterScreen(),
      ),
      GoRoute(
        path: '/match/:id',
        builder: (_, state) => MatchDetailsScreen(fixtureId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/leagues/:id',
        builder: (_, state) => LeagueDetailsScreen(leagueId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chips',
        builder: (_, __) => const ChipsScreen(),
      ),
      GoRoute(
        path: '/rewards',
        builder: (_, __) => const RewardsScreen(),
      ),
      GoRoute(
        path: '/rewards/:id',
        builder: (_, state) => RewardDetailsScreen(rewardId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/rules',
        builder: (_, __) => const RulesScreen(),
      ),
      GoRoute(
        path: '/privacy-policy',
        builder: (_, __) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (_, __) => const AboutEflScreen(),
      ),
      GoRoute(
        path: '/regional-wars',
        builder: (_, __) => const RegionalWarsScreen(),
      ),
      GoRoute(
        path: '/xp-level',
        builder: (_, __) => const PlayerLevelScreen(),
      ),
      GoRoute(
        path: '/h2h',
        builder: (_, __) => const H2hScreen(),
      ),
      GoRoute(
        path: '/xp-leaderboards',
        builder: (_, __) => const XpLeaderboardsScreen(),
      ),
      GoRoute(
        path: '/manager/:userId',
        builder: (_, state) => ManagerProfileScreen(userId: state.pathParameters['userId']!),
      ),
    ],
  );
});
