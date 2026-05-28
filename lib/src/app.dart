import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';
import 'services/auth_service.dart';
import 'services/boost_service.dart';
import 'services/profile_service.dart';
import 'theme.dart';
import 'ui/admin_dashboard.dart';
import 'ui/auth_screen.dart';
import 'ui/onboarding_screen.dart';
import 'ui/restaurant_boost_pages.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  try {
    return AuthService(Supabase.instance.client);
  } catch (_) {
    return AuthService(null);
  }
});

final profileServiceProvider = Provider<ProfileService>((ref) {
  try {
    return ProfileService(Supabase.instance.client);
  } catch (_) {
    return ProfileService(null);
  }
});

final boostServiceProvider = Provider<BoostService>((ref) {
  try {
    return BoostService(Supabase.instance.client);
  } catch (_) {
    return BoostService(null);
  }
});

final sessionProvider = StateProvider<AppSession?>((ref) => null);

final authBootstrapProvider = FutureProvider<AppSession?>((ref) {
  return ref.watch(authServiceProvider).currentSession();
});

final restaurantProfileProvider = FutureProvider<Restaurant?>((ref) {
  final session = ref.watch(sessionProvider);
  final service = ref.watch(profileServiceProvider);
  if (session == null || !service.isConfigured) {
    return Future.value(null);
  }
  return service.fetchRestaurant(session.userId);
});

final creatorProfileProvider = FutureProvider<Creator?>((ref) {
  final session = ref.watch(sessionProvider);
  final service = ref.watch(profileServiceProvider);
  if (session == null || !service.isConfigured) {
    return Future.value(null);
  }
  return service.fetchCreator(session.userId);
});

final adminCreatorsProvider = FutureProvider<List<Creator>>((ref) {
  final service = ref.watch(profileServiceProvider);
  if (!service.isConfigured) {
    return Future.value(const []);
  }
  return service.fetchCreatorsForAdmin();
});

final restaurantBoostsProvider =
    FutureProvider.family<List<Boost>, String>((ref, restaurantId) {
  final service = ref.watch(boostServiceProvider);
  if (!service.isConfigured) {
    return Future.value(const []);
  }
  return service.fetchBoosts(restaurantId);
});

final boostDetailProvider =
    FutureProvider.family<Boost?, String>((ref, boostId) {
  final service = ref.watch(boostServiceProvider);
  if (!service.isConfigured) {
    return Future.value(null);
  }
  return service.fetchBoost(boostId);
});

final boostCreatorMatchesProvider =
    FutureProvider.family<List<CreatorMatch>, Boost>((ref, boost) {
  final restaurant = ref.watch(restaurantProfileProvider).valueOrNull;
  final service = ref.watch(boostServiceProvider);
  if (restaurant == null || !service.isConfigured) {
    return Future.value(const []);
  }
  return service.fetchRecommendedCreators(restaurant: restaurant, boost: boost);
});

final creatorInvitesProvider =
    FutureProvider.family<List<BoostInvite>, String>((ref, creatorId) {
  final service = ref.watch(boostServiceProvider);
  if (!service.isConfigured) {
    return Future.value(const []);
  }
  return service.fetchCreatorInvites(creatorId);
});

final boostInvitesProvider =
    FutureProvider.family<List<BoostInvite>, String>((ref, boostId) {
  final service = ref.watch(boostServiceProvider);
  if (!service.isConfigured) {
    return Future.value(const []);
  }
  return service.fetchBoostInvites(boostId);
});

final boostTransactionProvider =
    FutureProvider.family<CampaignTransaction?, String>((ref, boostId) {
  final service = ref.watch(boostServiceProvider);
  if (!service.isConfigured) {
    return Future.value(null);
  }
  return service.fetchCampaignTransaction(boostId);
});

final adminBoostsProvider = FutureProvider<List<Boost>>((ref) {
  final service = ref.watch(boostServiceProvider);
  if (!service.isConfigured) {
    return Future.value(const []);
  }
  return service.fetchAllBoostsForAdmin();
});

final adminSubmittedInvitesProvider = FutureProvider<List<BoostInvite>>((ref) {
  final service = ref.watch(boostServiceProvider);
  if (!service.isConfigured) {
    return Future.value(const []);
  }
  return service.fetchSubmittedInvitesForAdmin();
});

final routerProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/restaurant',
        builder: (context, state) => const RestaurantEntry(),
      ),
      GoRoute(
        path: '/restaurant/boosts',
        builder: (context, state) => const RestaurantBoostsEntry(),
      ),
      GoRoute(
        path: '/restaurant/boosts/new',
        builder: (context, state) => const RestaurantBoostCreateEntry(),
      ),
      GoRoute(
        path: '/restaurant/boosts/:boostId',
        builder: (context, state) => RestaurantBoostDetailEntry(
          boostId: state.pathParameters['boostId']!,
        ),
      ),
      GoRoute(
        path: '/creator',
        builder: (context, state) => const CreatorEntry(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboard(),
      ),
    ],
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (session == null) {
        return location == '/' ? null : '/';
      }
      if (location == '/') {
        return switch (session.role) {
          UserRole.restaurant => '/restaurant',
          UserRole.creator => '/creator',
          UserRole.admin => '/admin',
        };
      }
      return null;
    },
  );
});

class FoodBuzzApp extends ConsumerStatefulWidget {
  const FoodBuzzApp({super.key});

  @override
  ConsumerState<FoodBuzzApp> createState() => _FoodBuzzAppState();
}

class _FoodBuzzAppState extends ConsumerState<FoodBuzzApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final session = await ref.read(authBootstrapProvider.future);
      if (mounted && session != null) {
        ref.read(sessionProvider.notifier).state = session;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Food Buzz',
      debugShowCheckedModeBanner: false,
      theme: buildFoodBuzzTheme(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
