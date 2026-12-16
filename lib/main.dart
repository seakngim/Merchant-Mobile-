import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_text.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/dark_mode.dart';
import 'data/app_settings.dart';
import 'data/merchant_account.dart';
import 'features/auth/auth_widgets.dart';
import 'features/auth/sign_in_screen.dart';
import 'features/profile/profile_state.dart';
import 'features/shell/merchant_shell.dart';

/// Red Ant Express — Merchant app (front-end only, mock data, no API).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Restore language, dark mode and the mock session so a reload keeps you
  // signed in on the same store and tab.
  final s = AppSettings.instance;
  await s.load();
  ProfileState.instance.darkMode = s.darkMode;
  AuthSession.deviceTrusted = s.deviceTrusted;
  final account = s.sessionValid ? Accounts.byId(s.accountId) : null;
  if (account != null) {
    Accounts.current = account;
    ProfileState.instance.applyAccount(account);
  }
  AppColors.dark = ProfileState.instance.darkMode;
  SystemChrome.setSystemUIOverlayStyle(overlayStyle());
  runApp(const RedAntMerchantApp());
}

class RedAntMerchantApp extends StatelessWidget {
  const RedAntMerchantApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([AppSettings.instance, ProfileState.instance]),
        builder: (context, _) {
          final lang = AppSettings.instance.language;
          // Kantumruy Pro + taller line height for Khmer, Noto Sans SC for Chinese.
          AppText.khmer = lang == AppLanguage.km;
          AppText.chinese = lang == AppLanguage.zh;
          // Profile › Dark mode → Figma "Dark" variable mode. Tokens are read at
          // build time; profile_screen reassembles the tree when this flips.
          AppColors.dark = ProfileState.instance.darkMode;
          SystemChrome.setSystemUIOverlayStyle(overlayStyle());
          return MaterialApp(
            title: 'Red Ant Merchant',
            debugShowCheckedModeBanner: false,
            locale: Locale(lang.name),
            supportedLocales: const [Locale('en'), Locale('km'), Locale('zh')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.current(),
            scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
              PointerDeviceKind.stylus,
            }),
            // home is route '/': left full width by the page frame (shell and
            // Sign in lay themselves out per size class).
            home: AppSettings.instance.sessionValid && Accounts.byId(AppSettings.instance.accountId) != null
                ? MerchantShell(initialTab: AppSettings.instance.lastTab)
                : const SignInScreen(),
            // Web/desktop: keep phone width (max 430) to match the 390-wide frames.
            // Dark mode is token-based (AppColors.dark), no colour filter.
            builder: (context, child) {
              final dark = ProfileState.instance.darkMode;
              return DarkScope(
                dark: dark,
                child: ColoredBox(
                  color: dark ? const Color(0xFF05080F) : const Color(0xFFE9EAEE),
                  child: LayoutBuilder(builder: (context, box) {
                    // Responsive frame: the app uses the whole window (compact
                    // < 600 · medium 600–1024 · wide > 1024 — see
                    // core/utils/responsive.dart). Wide content is capped by the
                    // shell pane (1120) and the page frame (760), not here.
                    // MediaQuery reports the frame so screens measure the space
                    // they really have; side insets only apply where the frame
                    // touches the screen edge; font scaling is honoured but
                    // capped 0.85–1.3× so pills, badges and bars never clip.
                    final mq = MediaQuery.of(context);
                    // No cap here: Sign in's dark background must reach the
                    // window edges. Wide content is capped by the shell
                    // (1120 pane) and the page frame (760 column) instead.
                    final w = box.maxWidth;
                    final margin = (box.maxWidth - w) / 2;
                    EdgeInsets side(EdgeInsets e) => e.copyWith(
                          left: (e.left - margin).clamp(0.0, e.left).toDouble(),
                          right: (e.right - margin).clamp(0.0, e.right).toDouble(),
                        );
                    return Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: w,
                        height: box.maxHeight,
                        child: MediaQuery(
                          data: mq.copyWith(
                            size: Size(w, box.maxHeight),
                            padding: side(mq.padding),
                            viewPadding: side(mq.viewPadding),
                            viewInsets: side(mq.viewInsets),
                          ),
                          child: MediaQuery.withClampedTextScaling(
                            minScaleFactor: 0.85,
                            maxScaleFactor: 1.3,
                            child: child ?? const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          );
        },
      );
}

/// Status / navigation bar icons: dark icons on light screens, light icons in
/// dark mode.
SystemUiOverlayStyle overlayStyle() => AppColors.dark
    ? const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFF0F172A),
        systemNavigationBarIconBrightness: Brightness.light,
      )
    : const SystemUiOverlayStyle(statusBarColor: Colors.transparent);
