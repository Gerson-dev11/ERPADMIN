import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/widgets/app_buttons.dart';
import 'package:frenzos/modules/auth/AuthController.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _userFocus = FocusNode();
  final _focus = FocusNode();
  bool _visible = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _userFocus.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    if (auth.busy || !_form.currentState!.validate()) return;
    await auth.signIn(_username.text.trim(), _password.text);
    if (!mounted) return;
    if (auth.user != null) {
      TextInput.finishAutofillContext(shouldSave: false);
    } else {
      _focus.requestFocus();
      _password.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _password.text.length,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final auth = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Card(
                elevation: 0,
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.65),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colors.outlineVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          child: Icon(
                            Icons.lock_outline_rounded,
                            color: colors.onSurface,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Iniciar sesión',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        auth.boundEmpresaNombre != null
                            ? 'Ingresa tu usuario y contraseña de ${auth.boundEmpresaNombre}.'
                            : 'Ingresa tu usuario y contraseña para continuar.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Form(
                        key: _form,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _username,
                              focusNode: _userFocus,
                              enabled: !auth.busy,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => _focus.requestFocus(),
                              maxLength: 120,
                              validator: (value) =>
                                  value == null || value.trim().length < 2
                                  ? 'Ingresa tu usuario.'
                                  : null,
                              decoration: InputDecoration(
                                labelText: 'Usuario',
                                counterText: '',
                                filled: true,
                                fillColor: colors.surfaceContainerLow,
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              focusNode: _focus,
                              enabled: !auth.busy,
                              obscureText: !_visible,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.go,
                              onFieldSubmitted: (_) => _submit(),
                              maxLength: 128,
                              validator: (value) =>
                                  value == null || value.isEmpty
                                  ? 'Ingresa tu contraseña.'
                                  : null,
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                counterText: '',
                                filled: true,
                                fillColor: colors.surfaceContainerLow,
                                prefixIcon: const Icon(Icons.key_rounded),
                                suffixIcon: IconButton(
                                  tooltip: _visible
                                      ? 'Ocultar contraseña'
                                      : 'Mostrar contraseña',
                                  onPressed: auth.busy
                                      ? null
                                      : () => setState(
                                          () => _visible = !_visible,
                                        ),
                                  icon: Icon(
                                    _visible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: auth.message == null
                              ? const SizedBox.shrink()
                              : Padding(
                                  key: ValueKey(auth.message),
                                  padding: const EdgeInsets.only(top: 12),
                                  child: _LoginErrorBanner(
                                    message: auth.message!,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      AppPrimaryButton(
                        label: auth.busy ? 'Ingresando…' : 'Ingresar',
                        loading: auth.busy,
                        compact: true,
                        onPressed: auth.busy ? null : _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginErrorBanner extends StatelessWidget {
  const _LoginErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 18,
                color: colors.onErrorContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
