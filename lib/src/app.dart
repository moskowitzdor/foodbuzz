import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';
import 'services/auth_service.dart';
import 'services/profile_service.dart';
import 'theme.dart';
import 'ui/admin_dashboard.dart';
import 'ui/auth_screen.dart';
import 'ui/onboarding_screen.dart';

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
