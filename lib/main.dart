import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'screens/auth.dart';
import 'screens/groups.dart' show JoinScreen;
import 'screens/kyc.dart' show promptVerification;
import 'screens/onboarding.dart';
import 'screens/payment.dart';
import 'screens/shell.dart';
import 'screens/support.dart';
import 'services/session.dart';
import 'theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// Remembers the route on top so the floating support button knows where it is.
class RouteTracker extends NavigatorObserver {
  final top = ValueNotifier<Route<dynamic>?>(null);
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _set(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _set(previousRoute);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == top.value) _set(previousRoute);
  }
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _set(newRoute);
  void _set(Route<dynamic>? r) => WidgetsBinding.instance.addPostFrameCallback((_) => top.value = r);
}

final routeTracker = RouteTracker();

/// Web only: the payment reference Squad returned with, shown once the member is signed in.
String? pendingWebPaymentRef;

/// Web only: a group or Ajo join code from an invite link (https://app.momrehoboth.com/?join=CODE).
String? pendingJoinCode;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kIsWeb) {
    // Squad sends web members back to https://app.momrehoboth.com/?pay_ref=... after paying.
    final ref = Uri.base.queryParameters['pay_ref'] ?? '';
    if (ref.isNotEmpty) pendingWebPaymentRef = ref;
    final join = (Uri.base.queryParameters['join'] ?? '').trim().toUpperCase();
    if (join.isNotEmpty) pendingJoinCode = join;
  } else {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(MomWealthApp(onboarded: prefs.getBool('onboarded') ?? false));
}

class MomWealthApp extends StatefulWidget {
  const MomWealthApp({super.key, required this.onboarded});
  final bool onboarded;
  @override
  State<MomWealthApp> createState() => _MomWealthAppState();
}

class _MomWealthAppState extends State<MomWealthApp> {
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    // Phone apps: momwealth://payment?ref=... comes back from the Squad checkout (see payment-complete.html).
    if (!kIsWeb) _linkSub = AppLinks().uriLinkStream.listen(_onLink);
  }

  void _onLink(Uri uri) {
    if (uri.scheme != 'momwealth' || uri.host != 'payment') return;
    final ref = uri.queryParameters['ref'] ?? '';
    PaymentFlow.returned(ref);
    final nav = navigatorKey.currentState;
    if (ref.isEmpty || nav == null) return;
    // If the result screen isn't already open (e.g. the app was restarted), open it.
    var showing = false;
    nav.popUntil((route) {
      if (route.settings.name == 'payment:$ref') showing = true;
      return true;
    });
    if (!showing) {
      nav.push(MaterialPageRoute(settings: RouteSettings(name: 'payment:$ref'), builder: (_) => PaymentResultScreen(reference: ref)));
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => Session(),
      child: MaterialApp(
        title: 'MOM Wealth',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        navigatorObservers: [routeTracker],
        theme: buildTheme(),
        builder: (context, child) => _SupportLayer(child: child ?? const SizedBox()),
        home: AuthGate(onboarded: widget.onboarded),
      ),
    );
  }
}

/// Decides what to show: onboarding, sign-in, loading, or the app.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.onboarded});
  final bool onboarded;
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late bool _onboarded = widget.onboarded;
  bool _joinPrompted = false;

  /// Opens the join screen for an invite link once the member is signed in and verified.
  void _handleJoinLink(Session s) {
    final code = pendingJoinCode;
    if (code == null) return;
    if (s.profile?.verified == true) {
      pendingJoinCode = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (_) => JoinScreen(initialCode: code)),
          ));
    } else if (!_joinPrompted) {
      // Joining needs verification first; the join screen opens by itself once it's done.
      _joinPrompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = navigatorKey.currentState?.overlay?.context;
        if (c != null) promptVerification(c, reason: 'Verify your details to join the group you were invited to.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    if (!s.authResolved) return const LoadingScreen();
    if (s.user == null) {
      if (!_onboarded) {
        return OnboardingScreen(onDone: () async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('onboarded', true);
          setState(() => _onboarded = true);
        });
      }
      return const AuthScreen();
    }
    if (!s.ready) return const LoadingScreen();
    final ref = pendingWebPaymentRef;
    if (ref != null) {
      pendingWebPaymentRef = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => navigatorKey.currentState?.push(
            MaterialPageRoute(settings: RouteSettings(name: 'payment:$ref'), builder: (_) => PaymentResultScreen(reference: ref)),
          ));
    }
    _handleJoinLink(s);
    return AppShell(key: AppShell.shellKey);
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/branding/splash-logo.png', width: 150),
            const SizedBox(height: 28),
            const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.6, color: AppColors.green)),
          ]),
        ),
      );
}

/// Draws the green chat button over every page once the member is signed in and verified.
/// Hidden on the support page itself, over bottom sheets and dialogs, and while typing.
class _SupportLayer extends StatelessWidget {
  const _SupportLayer({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final mq = MediaQuery.of(context);
    final eligible = s.user != null && s.ready;
    return Stack(children: [
      child,
      if (eligible && mq.viewInsets.bottom == 0)
        ValueListenableBuilder<Route<dynamic>?>(
          valueListenable: routeTracker.top,
          builder: (context, route, _) {
            if (route is PopupRoute || route?.settings.name == supportRouteName) return const SizedBox.shrink();
            final onTabs = route == null || route.isFirst;
            return Positioned(
              right: 16,
              bottom: mq.padding.bottom + (onTabs ? 84 : 20),
              child: SupportFab(
                onTap: () => navigatorKey.currentState?.push(
                  MaterialPageRoute(settings: const RouteSettings(name: supportRouteName), builder: (_) => const SupportScreen()),
                ),
              ),
            );
          },
        ),
    ]);
  }
}
