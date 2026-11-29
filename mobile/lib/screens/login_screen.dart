import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_role.dart';
import '../providers/devops_provider.dart';
import '../widgets/app_brand_mark.dart';
import '../widgets/theme_toggle_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.isDarkMode,
    required this.onToggleTheme,
    super.key,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  bool _obscurePassword = true;
  String? _activeAction;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _activeAction = 'sign-in');
    try {
      await context.read<DevOpsProvider>().signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } finally {
      if (mounted) setState(() => _activeAction = null);
    }
  }

  Future<void> _enterDemo(UserRole role) async {
    setState(() => _activeAction = role.name);
    try {
      await context.read<DevOpsProvider>().enterDemoMode(role: role);
    } finally {
      if (mounted) setState(() => _activeAction = null);
    }
  }

  void _clearErrors() {
    context.read<DevOpsProvider>().clearLoginMessages();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address';
    if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<DevOpsProvider>();

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wideWebLayout = kIsWeb && constraints.maxWidth >= 900;
            final brandPanel = _BrandPanel(
              wide: wideWebLayout,
              theme: theme,
            );
            final formPanel = _buildFormPanel(context, theme, provider);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: wideWebLayout ? 1200 : 480,
                  ),
                  child: wideWebLayout
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: brandPanel),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ThemeToggleButton(
                                      isDarkMode: widget.isDarkMode,
                                      onPressed: widget.onToggleTheme,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Welcome back',
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Sign in to monitor your pipelines and '
                                    'services.',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  formPanel,
                                  const SizedBox(height: 16),
                                  _LoginFootnote(theme: theme),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: ThemeToggleButton(
                                isDarkMode: widget.isDarkMode,
                                onPressed: widget.onToggleTheme,
                              ),
                            ),
                            const SizedBox(height: 16),
                            brandPanel,
                            const SizedBox(height: 24),
                            Text(
                              'Welcome back',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sign in to monitor your pipelines and services.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            formPanel,
                            const SizedBox(height: 16),
                            _LoginFootnote(theme: theme),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFormPanel(
    BuildContext context,
    ThemeData theme,
    DevOpsProvider provider,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _emailController,
                enabled: !provider.isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _clearErrors(),
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: _validateEmail,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                enabled: !provider.isLoading,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                onChanged: (_) => _clearErrors(),
                onFieldSubmitted: (_) => _signIn(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip:
                        _obscurePassword ? 'Show password' : 'Hide password',
                    onPressed: provider.isLoading
                        ? null
                        : () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: _validatePassword,
              ),
              if (provider.loginError != null ||
                  provider.errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          provider.loginError ?? provider.errorMessage!,
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Dismiss error',
                        onPressed: provider.isLoading
                            ? null
                            : provider.clearLoginMessages,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: provider.isLoading ? null : _signIn,
                child: provider.isLoading && _activeAction == 'sign-in'
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Signing in…'),
                        ],
                      )
                    : const Text('Sign in'),
              ),
              const SizedBox(height: 16),
              Text(
                'Or explore with sample data',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: provider.isLoading
                    ? null
                    : () => _enterDemo(UserRole.admin),
                icon: _activeAction == UserRole.admin.name
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.admin_panel_settings),
                label: const Text('Demo Admin'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: provider.isLoading
                    ? null
                    : () => _enterDemo(UserRole.viewer),
                icon: _activeAction == UserRole.viewer.name
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.visibility_outlined),
                label: const Text('Demo Viewer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({
    required this.wide,
    required this.theme,
  });

  final bool wide;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final brandContents = Column(
      crossAxisAlignment:
          wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisAlignment:
          wide ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        AppBrandMark(size: wide ? 72 : 56),
        const SizedBox(height: 16),
        Text(
          'DevOpsPilot',
          textAlign: wide ? TextAlign.left : TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ship confidently. Keep every service in view.',
          textAlign: wide ? TextAlign.left : TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (wide) ...[
          const SizedBox(height: 24),
          Text(
            'PIPELINES  ·  DEPLOYMENTS  ·  SERVICE HEALTH',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ],
    );

    if (!wide) return brandContents;

    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: brandContents,
    );
  }
}

class _LoginFootnote extends StatelessWidget {
  const _LoginFootnote({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Real sign-in uses your API account. Demo preview uses sample data only '
      'and makes no backend requests.',
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
