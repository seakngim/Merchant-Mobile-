# Red Ant Merchant — foundation contract (for everyone writing screens)

Flutter 3.38 / Dart 3.11 app at `/home/claude/red_ant_merchant`. Front-end only: mock data, no API,
no new packages (only `flutter`, `flutter_localizations`, `google_fonts`). Material icons only
(prefer `*_outlined` / `*_rounded` to match the 2px-stroke Lucide icons in Figma).

## Imports (relative from lib/features/<x>/file.dart)
```dart
import '../../core/i18n/tr.dart';            // tr(context,'English'), trn(context,'Accept in {t}',{'t':..}), T('English', style:..)
import '../../core/theme/app_colors.dart';   // AppColors.*
import '../../core/theme/app_text.dart';     // AppText.h1/h2/h3/title/bodyLarge/body/bodyStrong/label/caption/overline/button/display
import '../../core/theme/app_theme.dart';    // AppSpace.xs..xxl, AppRadius.*
import '../../core/widgets/app_button.dart'; // AppButton(label:'Accept order', type: ButtonType.primary|secondary|ghost|destructive|dark|success, size: ButtonSize.large(52)|medium(44), icon:, loading:, expand:true, onPressed:)
import '../../core/widgets/common.dart';     // see below
import '../../core/widgets/red_ant_logo.dart';// RedAntMark(height:), RedAntLogoTile(size:)
import '../../data/merchant_store.dart';     // MerchantStore.instance, money(double) -> "$12.40", mmss(int) -> "0:45"
import '../../data/models.dart';             // MerchantOrder, OrderLine, OrderStatus, Fulfilment, Product, ProductStatus, ProductSize, ProductAddOn, MerchantNotice, NoticeKind, StoreStatus
import '../../data/app_settings.dart';       // AppSettings.instance.language / setLanguage(AppLanguage.km)
```
AppButton, T, Pill, SectionHead, SheetHeader, OptionTile, AppTextField, EmptyState, FilterChips,
MerchantBar, SquareButton **translate their own label strings** — pass English.

## Tokens (Figma Semantic variables)
action/primary `#DC2626` (AppColors.actionPrimary, all CTAs) · brand/red-600 `#AC2125` (AppColors.brandLogo, logo only)
bg/muted `#F1F5F9` (page) · bg/canvas white (cards) · bg/subtle `#F8FAFC` · bg/inverse `#0F172A` · bgInverseRaised `#1E293B`
text primary `#0F172A` / body `#334155` / secondary `#64748B` / disabled `#94A3B8` · border `#E2E8F0`
success `#16A34A`/bg `#DCFCE7` · warning `#D97706`/bg `#FEF3C7` · info `#0EA5E9`/bg `#E0F2FE` · violet `#7C3AED`/bg `#EDE9FE`
Cards: white, 1px `#E2E8F0`, radius 18–20, padding 16–18. Page gutter 16. Font Inter; order numbers JetBrains Mono → `mono(14)`.

## common.dart widgets
- `showToast(context, 'Order accepted', icon:, action:'Undo', onAction:)` — dark floating toast (translated).
- `AppCard(child:, padding:, onTap:, color:, borderColor:, borderWidth:, radius:)`
- `Pill('NEW', fg:, bg:)`, `Pill.success/warning/danger/info/neutral('Active', dot:, icon:)`
- `IconTile(Icons.x, fg:, bg:, size:40)`, `InitialsAvatar('SK', size:36)`
- `SectionHead('Pending orders', badge:'3 waiting', action:'See all', onAction:)`
- `SquareButton(icon:, onTap:, tooltip:, filled:true(red +), dark:, badge:)`
- `MerchantBar('Pending orders', actions:[SquareButton(...)], subtitle:, bottom:)` — the light header with 40×40 back square + centered bold title. Use as `appBar:`.
- `showCardSheet<T>(context, builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, ...), scroll:false)` — the "· Card" sheet frames (floating card, radius 24, handle). ALWAYS use this for sheets.
- `SheetHeader('Reject order?', subtitle:, icon:, iconFg:, iconBg:, center:)`
- `OptionTile(label:, sub:, selected:, onTap:, icon:)` — radio rows inside sheets.
- `AppTextField(label:, controller:, hint:, icon:, prefixText:, suffix:, obscure:, error:, helper:, keyboard:, onChanged:)`
- `EmptyState(icon:, title:, body:, action:, onAction:)`
- `FilterChips(labels:[...], counts:[...], selected:, onSelected:, dark:false)` — horizontal chips (red outline when selected; `dark:true` = black selected chip with count badge like Products).

## State (lib/data/merchant_store.dart) — listen with ListenableBuilder(listenable: MerchantStore.instance, ...)
`status` StoreStatus, `pauseOrders(String)`, `closeStore(String)`, `reopen()`;
`orders`, `pending`, `byStatus(s)`, `count(s)`, `order(id)`, `accept(id)`, `reject(id, reason)`, `markReady(id)`,
`handOver(id)`, `complete(id)`, `printTicket(id)`, `reportProblem(id, text)`; pending orders tick `acceptWithin` (seconds) every second;
`products`, `product(id)`, `categories`, `addProduct(p)`, `updateProduct(p, (p){...})`, `deleteProduct(id)`, `setStock(id,n)`;
`notices`, `unreadCount`, `markRead(id)`, `markAllRead()`, `touch()`; `grossToday/commissionToday/netToday`.
Do NOT edit merchant_store.dart / models.dart / mock_data.dart / common.dart / tr.dart. If you need more helpers put them in your own files.

## Navigation
App starts at `SignInScreen` (features/auth/sign_in_screen.dart). After sign-in: `Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const MerchantShell()), (_) => false)` (features/shell/merchant_shell.dart).
Tabs: 0 Home `DashboardScreen`, 1 Orders `OrdersScreen`, 2 Menu `MenuScreen`, 3 Reports `ReportsScreen`, 4 Profile `ProfileScreen` — each MUST have a `const` constructor, no args, and render its own Scaffold (no bottom bar: the shell draws it; leave ~110px bottom padding in scroll views). Switch tab: `MerchantShell.go(context, 1)`.
Pushed screens: `Navigator.push(context, MaterialPageRoute(builder: (_) => X()))` — they have their own Scaffold + MerchantBar, no tab bar.

## Public classes each area must provide (exact names — other areas import them)
- auth/sign_in_screen.dart: `SignInScreen` (+ forgot password, OTP, locked … in auth/ files)
- orders/orders_screen.dart: `OrdersScreen` (tab OR1); orders/pending_orders_screen.dart: `PendingOrdersScreen`;
  orders/order_detail_screen.dart: `OrderDetailScreen(orderId: '#RA-48231')`; orders/reject_order_sheet.dart: `Future<bool?> showRejectOrderSheet(BuildContext context, String orderId)` (returns true if rejected)
- notifications/notifications_screen.dart: `NotificationsScreen`, `NotificationDetailScreen(noticeId:)`
- products/menu_screen.dart: `MenuScreen` (tab MN1); products/products_screen.dart: `ProductsScreen` (PM1);
  products/product_detail_screen.dart: `ProductDetailScreen(productId:)`; products/add_product_screen.dart: `AddProductScreen({Product? edit})`;
  products/stock_screen.dart: `StockScreen` (MQ2)
- profile/profile_screen.dart: `ProfileScreen` (tab PF1); profile/side_menu.dart: `MerchantSideMenu` (a Drawer widget, MM1) and `Future<void> showSignOutSheet(BuildContext context)`;
  profile/language_screen.dart: `LanguageScreen`
- dashboard/dashboard_screen.dart: `DashboardScreen` (owned by the lead). reports/reports_screen.dart: `ReportsScreen` (lead).

## i18n
Every user-visible English string goes through `tr/trn/T` (or a widget above that translates). Add Khmer + Chinese for
ALL your strings to your own dictionary file `lib/core/i18n/dict_<area>.dart` (maps `km<Area>` / `zh<Area>`, keys = exact English;
escape `$` as `\$` and `'` as `\'`). Use natural Khmer (Red Ant = រ៉េតអាន). Don't translate store/product/customer names, order numbers, prices.

## Rules
- Auth fields (email, phone, password, OTP) are ALWAYS empty when a screen opens; never pre-fill, never real credentials.
- Product photos: if you download Figma image assets, save them under `assets/products/<snake_name>.png` (curl -L) and set `Product.asset`
  only via your own code paths (or tell the lead); otherwise render `Product.emoji` on `Product.tint`.
- Syntax check every file: `python3 /tmp/claude-0/-home-claude/87f17c87-7ccb-5438-985e-c456bff8ed49/scratchpad/dartcheck.py <files>` (must print `files with errors: 0`). No Flutter SDK here, so also double-check types/APIs by reading the foundation files.

## Updates (phase 2)
- `MerchantShell.go(context, tab)` works from any pushed screen (pops to the tabs, then switches). `MerchantShell.openDrawer()` opens the side menu.
- Real analyzer: `/opt/analyze.sh lib/features/<area> lib/core/i18n/dict_<area>.dart` must report **0 errors** (warnings: fix; `onReorder` infos ok).
- Existing screens you can push: `PayoutsScreen()`, `PayoutDetailScreen()` (dashboard/payouts_screen.dart), `RevenueScreen()`, `ReportsScreen()`,
  `EditStoreProfileScreen()`, `ProductsScreen()`, `ProductDetailScreen(productId:)`, `AddProductScreen()`, `OrderDetailScreen(orderId:)`.
- **Promotions** (`lib/features/promotions/`): `PromotionsScreen()` list + `CreatePromotionScreen({editId, copyFromId, openListOnPublish})`; state in `PromotionsState.instance`. Reached from the Dashboard quick action, side menu and Profile → Promotions.
- **Payouts** (`lib/features/payouts/`): `PayoutAccountScreen()` / `PayoutScheduleScreen()` backed by `PayoutAccountState.instance` (current account + frequency, shown live on `PayoutsScreen` and Profile), plus `ReportReadyScreen` / `ReportViewerScreen` / `showShareReportSheet` — the export sheet pushes `ReportReadyScreen` after download.
- **Store** (`lib/features/store/`, import `store.dart`): `StoreLocationScreen` (pops the street), `StorePreviewScreen`, `showShareStoreLinkSheet`, mock `pickPhoto(...)` → `MockPhoto` / `MockPhotoView`, `StoreMedia.instance` (cover, logo, address). Used by Edit store profile (cover, logo, location, preview) and Add product (photo sources).
- **Dark mode** is token-based (Figma Light/Dark variable modes): every `AppColors.*` is a getter switched by `AppColors.dark`
  (set from `ProfileState.instance.darkMode`; Profile › Dark mode flips it and calls `WidgetsBinding.instance.reassembleApplication()`).
  So tokens are **not const**: no `const` around them, no `static const` with them, and colour defaults use `Color? x` + a getter
  (`Color get fg => _fg ?? AppColors.x`). Use `AppColors.bgCanvas` (not `Colors.white`) for surfaces; `Colors.white` only as
  foreground on red/dark/photo. `DarkExempt` is now a no-op pass-through.
