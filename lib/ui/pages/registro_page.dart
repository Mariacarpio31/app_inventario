import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/spacing.dart';
import '../../state/auth_provider.dart';
import '../atoms/app_button.dart';
import '../atoms/app_text_field.dart';
import '../molecules/app_snack_bar.dart';

/// Las reglas son las de la API (`RegisterDto`). El rol no se elige: la API
/// crea siempre cuentas de BODEGUERO.
class RegistroPage extends StatefulWidget {
  const RegistroPage({super.key});

  @override
  State<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends State<RegistroPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final entro = await auth.registrar(
      nombre: _nombre.text,
      email: _email.text,
      password: _password.text,
    );
    if (!entro && mounted) showAppSnackBar(context, auth.error!);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ocupado = context.select<AuthProvider, bool>((a) => a.ocupado);
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Spacing.xl),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Spacing.lg,
              children: [
                AppTextField(
                  label: 'Nombre',
                  controller: _nombre,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa tu nombre'
                      : null,
                ),
                AppTextField(
                  label: 'Correo',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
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
                  helper: 'Mínimo 8 caracteres',
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Mínimo 8 caracteres'
                      : null,
                ),
                Text(
                  'Las cuentas nuevas son de bodeguero.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                AppButton(
                  label: ocupado ? 'Creando…' : 'Registrarme',
                  onPressed: ocupado ? null : _crear,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
