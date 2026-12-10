import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/utils.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_text_input.dart';

class EmailVerificationScreen extends StatefulWidget {
  final String email;

  const EmailVerificationScreen({Key? key, required this.email}) : super(key: key);

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  String _code = '';

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.background, colors.backgroundAccent],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const AppLogo(
                    size: 72,
                    containerSize: 88,
                    backgroundColor: Colors.white,
                    borderRadius: 30,
                  ),
                  const SizedBox(height: Spacing.md),
                  Text(
                    'Verificar correo',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Hemos enviado un código de verificación de 6 dígitos a:\n${widget.email}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      'Por favor, revisa tu bandeja de entrada o carpeta de correo no deseado (spam).',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.warning,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: Spacing.xl),
                  AppTextInput(
                    label: 'Código de verificación',
                    placeholder: '123456',
                    icon: LucideIcons.key_round,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    value: _code,
                    onChanged: (val) {
                      setState(() {
                        _code = val;
                      });
                    },
                  ),
                  const SizedBox(height: Spacing.xl),
                  AppButton(
                    title: 'Verificar cuenta',
                    loading: appData.isLoading,
                    onPressed: () async {
                      final codeTrim = _code.trim();
                      if (codeTrim.length != 6) {
                        showCustomSnackBar(
                          context,
                          message: 'El código debe tener 6 dígitos',
                          variant: 'error',
                        );
                        return;
                      }

                      final success = await appData.verifyEmail(widget.email, codeTrim);
                      if (success && mounted) {
                        showCustomSnackBar(
                          context,
                          message: '¡Correo verificado con éxito! Ya puedes iniciar sesión.',
                          variant: 'success',
                        );
                        Navigator.pop(context); // Return to login
                      } else if (mounted) {
                        showCustomSnackBar(
                          context,
                          message: 'Código de verificación incorrecto. Por favor, inténtalo de nuevo.',
                          variant: 'error',
                        );
                      }
                    },
                    icon: LucideIcons.circle_check,
                  ),
                  const SizedBox(height: Spacing.xl),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Volver al inicio de sesión',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
