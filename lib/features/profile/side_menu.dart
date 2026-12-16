import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/app_settings.dart';
import '../../data/merchant_store.dart';
import '../auth/sign_in_screen.dart';
import 'profile_widgets.dart';

// The MM1 side menu (drawer) was removed (2026-12-14): the app navigates with
// the bottom tab bar only, on every screen size. Its destinations remain
// reachable from Dashboard quick actions and Profile. This file now only
// holds the sign-out sheet.

/// MM2 · Sign out sheet (card). Confirms, then returns to Sign in.
Future<void> showSignOutSheet(BuildContext context) async {
  final ok = await showCardSheet<bool>(
    context,
    builder: (ctx) {
      final waiting = MerchantStore.instance.pending.length;
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetTitleRow(
          'Sign out of Merchant Center?',
          subtitle: 'Your store stays open. New orders will still ring on other signed-in devices.',
          icon: Icons.lock_outline_rounded,
        ),
        if (waiting > 0) ...[
          const SizedBox(height: 16),
          InfoNote(
            trn(ctx, '{n} orders are waiting. Sign out only if someone else is handling them.', {'n': waiting}),
            translate: false,
            icon: Icons.warning_amber_rounded,
            fg: AppColors.warning,
            bg: AppColors.warningBg,
          ),
        ],
        const SizedBox(height: 18),
        AppButton(label: 'Sign out', onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 8),
        SheetTextButton('Stay signed in', onTap: () => Navigator.pop(ctx, false)),
      ]);
    },
  );
  if (ok == true && context.mounted) {
    LoadingGate.reset(); // next sign-in loads the screens again
    AppSettings.instance.endSession(); // a reload now opens Sign in
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      fullWidthRoute<void>('signin', (_) => const SignInScreen()),
      (_) => false,
    );
  }
}
