import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'account.dart';
import 'data.dart';
import 'network.dart';
import 'services.dart';
import 'session.dart';
import 'theme.dart';

/// Persisted light/dark preference.
class ThemeModeCubit extends Cubit<ThemeMode> {
  ThemeModeCubit(this._services, ThemeMode fallback)
    : super(
        ThemeMode.values.asNameMap()[_services.preferences.getString(
              _key(_services),
            )] ??
            fallback,
      );

  final AppServices _services;

  static String _key(AppServices s) => '${s.namespace}.themeMode';

  void set(ThemeMode mode) {
    _services.preferences.setString(_key(_services), mode.name);
    emit(mode);
  }

  void toggle() =>
      set(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}

/// MaterialApp wired to a [Brand], the persisted theme mode, onboarding and the
/// account session.
class BrandedApp extends StatefulWidget {
  const BrandedApp({
    super.key,
    required this.services,
    required this.title,
    required this.brand,
    required this.home,
    this.providers = const [],
    this.intro = const [],
    this.requiresAccount = false,
    this.authArtwork,
  });

  final AppServices services;
  final String title;
  final Brand brand;
  final Widget home;

  /// App-wide bloc providers, placed above the navigator. Created once the
  /// account requirement is met and recreated when the account or data resets.
  final List<BlocProvider> providers;

  /// Onboarding pages shown on first launch.
  final List<IntroSlide> intro;

  /// Shows sign-in before [home].
  final bool requiresAccount;

  /// Header illustration of the sign-in page.
  final Widget? authArtwork;

  @override
  State<BrandedApp> createState() => _BrandedAppState();
}

class _BrandedAppState extends State<BrandedApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final StreamSubscription<AppFailure> _failures;

  @override
  void initState() {
    super.initState();
    _failures = writeFailures.stream.listen(
      (failure) => _messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message))),
    );
  }

  @override
  void dispose() {
    _failures.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<ThemeModeCubit>(
        create: (_) =>
            ThemeModeCubit(widget.services, widget.brand.defaultMode),
      ),
      BlocProvider<AccountCubit>(create: (_) => AccountCubit(widget.services)),
    ],
    child: BlocSelector<AccountCubit, AccountState, (int, String?)>(
      selector: (account) => (account.generation, account.user?.id),
      builder: (context, scope) {
        final isLocked = widget.requiresAccount && scope.$2 == null;
        final app = BlocBuilder<ThemeModeCubit, ThemeMode>(
          builder: (context, mode) => MaterialApp(
            title: widget.title,
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: _messenger,
            theme: widget.brand.theme(Brightness.light),
            darkTheme: widget.brand.theme(Brightness.dark),
            themeMode: mode,
            home: AccountGate(
              title: widget.title,
              intro: widget.intro,
              requiresAccount: widget.requiresAccount,
              authArtwork: widget.authArtwork,
              child: widget.home,
            ),
          ),
        );
        return KeyedSubtree(
          key: ValueKey(scope),
          child: isLocked || widget.providers.isEmpty
              ? app
              : MultiBlocProvider(providers: widget.providers, child: app),
        );
      },
    ),
  );
}

/// App-bar action that flips light and dark mode.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: isDark ? 'Light mode' : 'Dark mode',
      onPressed: () => context.read<ThemeModeCubit>().set(
        isDark ? ThemeMode.light : ThemeMode.dark,
      ),
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
    );
  }
}

class ShellTab {
  const ShellTab({
    required this.label,
    required this.icon,
    required this.page,
    this.selectedIcon,
    this.badge,
  });

  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final Widget page;

  /// Builds a live badge count; zero hides it.
  final int Function(BuildContext context)? badge;
}

/// Tab scaffold: bottom bar on phones, navigation rail on wide screens.
/// Each tab page supplies its own [Scaffold].
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.tabs});

  final List<ShellTab> tabs;

  /// Switches the enclosing shell to tab [index].
  static void goTo(BuildContext context, int index) =>
      context.findAncestorStateOfType<_AppShellState>()?._select(index);

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  Widget _icon(ShellTab tab, {required bool selected}) => Builder(
    builder: (context) {
      final count = tab.badge?.call(context) ?? 0;
      return Badge.count(
        count: count,
        isLabelVisible: count > 0,
        child: Icon(selected ? tab.selectedIcon ?? tab.icon : tab.icon),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final body = IndexedStack(
      index: _index,
      children: [
        for (final (i, tab) in widget.tabs.indexed)
          TickerMode(enabled: i == _index, child: tab.page),
      ],
    );
    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final tab in widget.tabs)
                  NavigationRailDestination(
                    icon: _icon(tab, selected: false),
                    selectedIcon: _icon(tab, selected: true),
                    label: Text(tab.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: body,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            for (final (i, tab) in widget.tabs.indexed)
              NavigationDestination(
                key: ValueKey('nav_$i'),
                icon: _icon(tab, selected: false),
                selectedIcon: _icon(tab, selected: true),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}

extension NavigationContext on BuildContext {
  Future<T?> push<T>(Widget page) =>
      Navigator.of(this).push<T>(MaterialPageRoute(builder: (_) => page));

  void pop<T>([T? result]) => Navigator.of(this).pop(result);

  void toast(String message) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );

  /// Scrollable, keyboard-aware modal sheet.
  Future<T?> sheet<T>(WidgetBuilder builder) => showModalBottomSheet<T>(
    context: this,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: builder(context),
    ),
  );

  Future<bool> confirm({
    required String title,
    String? message,
    String action = 'Confirm',
  }) async =>
      await showDialog<bool>(
        context: this,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: message == null ? null : Text(message),
          actions: [
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 42)),
              onPressed: () => context.pop(true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}
