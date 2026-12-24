import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'auth.dart';
import 'config.dart';
import 'network.dart';
import 'session.dart';
import 'theme.dart';
import 'validators.dart';
import 'widgets.dart';

/// One onboarding page. Supply [artwork] for product-specific illustration.
class IntroSlide {
  const IntroSlide({
    required this.title,
    required this.body,
    required this.icon,
    this.artwork,
  });

  final String title;
  final String body;
  final IconData icon;
  final Widget? artwork;
}

/// Shows onboarding, then sign-in when required, then [child].
class AccountGate extends StatelessWidget {
  const AccountGate({
    super.key,
    required this.title,
    required this.intro,
    required this.requiresAccount,
    required this.child,
    this.authArtwork,
  });

  final String title;
  final List<IntroSlide> intro;
  final bool requiresAccount;
  final Widget child;
  final Widget? authArtwork;

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<AccountCubit, AccountState>(
        listenWhen: (before, after) =>
            before.user?.id != after.user?.id ||
            before.generation != after.generation,
        listener: (context, _) =>
            Navigator.of(context).popUntil((route) => route.isFirst),
        builder: (context, session) {
          if (!session.introSeen && intro.isNotEmpty) {
            return IntroPage(slides: intro);
          }
          if (requiresAccount && session.user == null) {
            return SignInPage(title: title, artwork: authArtwork);
          }
          return child;
        },
      );
}

class IntroPage extends StatefulWidget {
  const IntroPage({super.key, required this.slides});

  final List<IntroSlide> slides;

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == widget.slides.length - 1) {
      context.read<AccountCubit>().completeIntro();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == widget.slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: Gap.sm),
                child: TextButton(
                  onPressed: context.read<AccountCubit>().completeIntro,
                  child: const Text('Skip'),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _index = index),
                children: [
                  for (final (i, slide) in widget.slides.indexed)
                    _IntroSlideView(slide: slide, seed: i),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Row(
                children: [
                  for (var i = 0; i < widget.slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == _index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: i == _index
                            ? context.colors.primary
                            : context.colors.outlineVariant,
                      ),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _next,
                    child: Text(isLast ? 'Get started' : 'Continue'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroSlideView extends StatelessWidget {
  const _IntroSlideView({required this.slide, required this.seed});

  final IntroSlide slide;
  final int seed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SizedBox.expand(
            child:
                slide.artwork ??
                ArtTile(
                  color: context.colors.primary,
                  icon: slide.icon,
                  seed: seed + 3,
                  radius: 28,
                  iconSize: 96,
                ),
          ),
        ),
        const SizedBox(height: 28),
        Text(slide.title, style: context.text.headlineMedium),
        const SizedBox(height: Gap.sm),
        Text(
          slide.body,
          style: context.text.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

/// Shared layout and submit handling of the authentication forms.
class _AuthForm extends StatefulWidget {
  const _AuthForm({
    required this.headline,
    required this.message,
    required this.submitLabel,
    required this.onSubmit,
    required this.fields,
    this.artwork,
    this.footer = const [],
  });

  final String headline;
  final String message;
  final String submitLabel;
  final Future<void> Function() onSubmit;
  final List<Widget> fields;
  final Widget? artwork;
  final List<Widget> footer;

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        children: [
          if (widget.artwork != null) ...[
            SizedBox(height: 168, child: widget.artwork),
            const SizedBox(height: 28),
          ],
          Text(widget.headline, style: context.text.headlineMedium),
          const SizedBox(height: 6),
          Text(
            widget.message,
            style: context.text.bodyLarge?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          for (final field in widget.fields)
            Padding(padding: const EdgeInsets.only(bottom: 14), child: field),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                _error!,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.error,
                ),
              ),
            ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(widget.submitLabel),
          ),
          const SizedBox(height: 8),
          ...widget.footer,
        ],
      ),
    ),
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.controller});

  final TextEditingController controller;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _hidden,
    validator: Validators.password,
    autofillHints: const [AutofillHints.password],
    decoration: InputDecoration(
      labelText: 'Password',
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    ),
  );
}

class _EmailField extends StatelessWidget {
  const _EmailField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.emailAddress,
    autocorrect: false,
    validator: Validators.email,
    autofillHints: const [AutofillHints.email],
    decoration: const InputDecoration(labelText: 'Email'),
  );
}

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.title, this.artwork});

  final String title;
  final Widget? artwork;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController(
    text: AppConfig.hasDemoAccount ? DemoAccount.email : null,
  );
  final _password = TextEditingController(
    text: AppConfig.hasDemoAccount ? DemoAccount.password : null,
  );

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _AuthForm(
      artwork: widget.artwork,
      headline: 'Welcome back',
      message: AppConfig.hasDemoAccount
          ? 'A demo account is filled in for you.'
          : 'Sign in to ${widget.title}.',
      submitLabel: 'Sign in',
      onSubmit: () =>
          context.read<AccountCubit>().signIn(_email.text, _password.text),
      fields: [
        _EmailField(controller: _email),
        _PasswordField(controller: _password),
      ],
      footer: [
        TextButton(
          onPressed: () => context.push<void>(const ForgotPasswordPage()),
          child: const Text('Forgot password?'),
        ),
        TextButton(
          onPressed: () => context.push<void>(SignUpPage(title: widget.title)),
          child: Text('New to ${widget.title}? Create an account'),
        ),
      ],
    ),
  );
}

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key, required this.title});

  final String title;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: _AuthForm(
      headline: 'Create your account',
      message: 'It takes less than a minute.',
      submitLabel: 'Create account',
      onSubmit: () => context.read<AccountCubit>().signUp(
        _name.text,
        _email.text,
        _password.text,
      ),
      fields: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          validator: Validators.required,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        _EmailField(controller: _email),
        _PasswordField(controller: _password),
      ],
    ),
  );
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: _AuthForm(
      headline: 'Reset your password',
      message: 'We will email you a link if the address has an account.',
      submitLabel: 'Send reset link',
      onSubmit: () async {
        await context.read<AccountCubit>().requestPasswordReset(_email.text);
        if (!context.mounted) return;
        context
          ..pop<void>()
          ..toast(
            AppConfig.hasDemoAccount
                ? 'Demo mode: no email is sent'
                : 'Check your inbox for the link',
          );
      },
      fields: [_EmailField(controller: _email)],
    ),
  );
}

/// Titled group of settings rows.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        child: Text(
          title,
          style: context.text.labelLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
      Card(
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const Divider(indent: 16),
              child,
            ],
          ],
        ),
      ),
    ],
  );
}

/// Account, appearance, data and legal settings. Pass product preferences as
/// [sections].
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.appName,
    this.sections = const [],
    this.privacy = const [],
  });

  final String appName;
  final List<Widget> sections;

  /// Plain statements shown on the privacy page.
  final List<String> privacy;

  Future<void> _export(BuildContext context) async {
    final session = context.read<AccountCubit>();
    final confirmed = await context.confirm(
      title: 'Copy all your data?',
      message:
          'Everything stored in $appName goes to the clipboard as readable '
          'text, where other apps may see it.',
      action: 'Copy',
    );
    if (!confirmed) return;
    try {
      final json = await session.exportData();
      await Clipboard.setData(ClipboardData(text: json));
      if (context.mounted) context.toast('Your data was copied as JSON');
    } on AppFailure catch (failure) {
      if (context.mounted) context.toast(failure.message);
    }
  }

  Future<void> _reset(BuildContext context) async {
    final session = context.read<AccountCubit>();
    final confirmed = await context.confirm(
      title: 'Reset demo data?',
      message: 'Your changes are removed and the sample data returns.',
      action: 'Reset',
    );
    if (confirmed) await session.resetDemoData();
  }

  Future<void> _signOut(BuildContext context) async {
    final session = context.read<AccountCubit>();
    if (await context.confirm(title: 'Sign out?', action: 'Sign out')) {
      await session.signOut();
    }
  }

  Future<void> _delete(BuildContext context) async {
    final session = context.read<AccountCubit>();
    final confirmed = await context.confirm(
      title: 'Delete your account?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    try {
      await session.deleteAccount();
    } on AppFailure catch (failure) {
      if (context.mounted) context.toast(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select((AccountCubit c) => c.state.user);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (user != null)
            AppCard(
              onTap: () => context.push<void>(EditProfilePage(user: user)),
              child: Row(
                children: [
                  Avatar(user.name, size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleMedium,
                        ),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ...sections,
          SettingsSection(
            title: 'Appearance',
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Auto'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                    ],
                    selected: {context.watch<ThemeModeCubit>().state},
                    onSelectionChanged: (modes) =>
                        context.read<ThemeModeCubit>().set(modes.first),
                  ),
                ),
              ),
            ],
          ),
          SettingsSection(
            title: 'Data and privacy',
            children: [
              ListTile(
                leading: const Icon(Icons.ios_share_rounded),
                title: const Text('Export my data'),
                onTap: () => _export(context),
              ),
              if (AppConfig.useMock)
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded),
                  title: const Text('Reset demo data'),
                  onTap: () => _reset(context),
                ),
              if (privacy.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded),
                  title: const Text('Privacy'),
                  onTap: () => context.push<void>(PrivacyPage(points: privacy)),
                ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Open-source licences'),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: appName,
                  applicationVersion: '1.0.0',
                ),
              ),
            ],
          ),
          if (user != null)
            SettingsSection(
              title: 'Account',
              children: [
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Sign out'),
                  onTap: () => _signOut(context),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: const Text('Delete account'),
                  textColor: context.colors.error,
                  iconColor: context.colors.error,
                  onTap: () => _delete(context),
                ),
              ],
            ),
          const SizedBox(height: 24),
          Text(
            '$appName 1.0.0',
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.user});

  final AccountUser user;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final _name = TextEditingController(text: widget.user.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: _AuthForm(
      headline: 'Your profile',
      message: widget.user.email,
      submitLabel: 'Save changes',
      onSubmit: () async {
        await context.read<AccountCubit>().updateName(_name.text);
        if (!context.mounted) return;
        context
          ..pop<void>()
          ..toast('Profile updated');
      },
      fields: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          validator: Validators.required,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
      ],
    ),
  );
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key, required this.points});

  final List<String> points;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Privacy')),
    body: ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: points.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 20,
            color: context.colors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(points[index], style: context.text.bodyLarge)),
        ],
      ),
    ),
  );
}
