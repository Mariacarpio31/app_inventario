import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_config.dart';
import '../../core/theme/spacing.dart';
import '../../state/auth_provider.dart';
import '../atoms/app_button.dart';
import '../atoms/app_text_field.dart';
import '../molecules/app_snack_bar.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    // Si llegamos aquí porque la sesión venció, se avisa al entrar.
    WidgetsBinding.instance.addPostFrameCallback((_) => _avisar());
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _avisar() {
    if (!mounted) return;
    final error = context.read<AuthProvider>().error;
    if (error != null) showAppSnackBar(context, error);
  }

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) return;
    // Si entra, no hay que navegar: el router ve la sesión y redirige.
    final entro = await context.read<AuthProvider>().iniciarSesion(
      _email.text,
      _password.text,
    );
    if (!entro) _avisar();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final ocupado = context.select<AuthProvider, bool>((a) => a.ocupado);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Spacing.lg,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(Spacing.xl),
                        ),
                        child: Icon(
                          Icons.inventory_2,
                          size: 36,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                    ),
                    Text('Inventarios', style: theme.textTheme.headlineMedium),
                    Text(
                      'Inicia sesión para continuar',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Spacing.sm),
                    AppTextField(
                      label: 'Correo',
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      suffixIcon: const Icon(Icons.mail_outline),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Ingresa un correo válido'
                          : null,
                    ),
                    AppTextField(
                      label: 'Contraseña',
                      controller: _password,
                      obscure: _obscure,
                      suffixIcon: IconButton(
                        tooltip: _obscure
                            ? 'Mostrar contraseña'
                            : 'Ocultar contraseña',
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? 'Mínimo 6 caracteres'
                          : null,
                    ),
                    const SizedBox(height: Spacing.sm),
                    AppButton(
                      label: ocupado ? 'Entrando…' : 'Iniciar sesión',
                      onPressed: ocupado ? null : _entrar,
                    ),
                    AppButton(
                      label: 'Crear cuenta',
                      style: AppButtonStyle.text,
                      onPressed: ocupado
                          ? null
                          : () => context.push('/registro'),
                    ),
                    if (!ApiConfig.usarApi)
                      Text(
                        'Modo demo: admin@inventarios.com / Admin1234 o '
                        'bodega@inventarios.com / Bodega123',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
