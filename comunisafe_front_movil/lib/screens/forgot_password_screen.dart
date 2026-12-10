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

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  int _step = 1; // 1: Enter email, 2: Enter code & new password
  String _email = '';
  String _code = '';
  String _newPassword = '';
  String _confirmPassword = '';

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
                    _step == 1 ? 'Recuperar clave' : 'Nueva contraseña',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _step == 1
                        ? 'Ingresa tu correo para recibir un código de recuperación.'
                        : 'Ingresa el código que se ha enviado a tu correo y tu nueva contraseña.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: Spacing.xl),
                  if (_step == 1) ...[
                    AppTextInput(
                      label: 'Correo electrónico',
                      placeholder: 'tu@email.com',
                      icon: LucideIcons.mail,
                      keyboardType: TextInputType.emailAddress,
                      value: _email,
                      onChanged: (val) {
                        setState(() {
                          _email = val;
                        });
                      },
                    ),
                    const SizedBox(height: Spacing.xl),
                    AppButton(
                      title: 'Enviar código',
                      loading: appData.isLoading,
                      onPressed: () async {
                        final emailTrim = _email.trim();
                        final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                        if (!emailRegExp.hasMatch(emailTrim)) {
                          showCustomSnackBar(
                            context,
                            message: 'Ingresa un correo electrónico con formato válido',
                            variant: 'error',
                          );
                          return;
                        }

                        final success = await appData.sendForgotPasswordCode(emailTrim);
                        if (success && mounted) {
                          showCustomSnackBar(
                            context,
                            message: 'Código enviado. Revisa tu correo.',
                            variant: 'success',
                          );
                          setState(() {
                            _step = 2;
                          });
                        } else if (mounted) {
                          showCustomSnackBar(
                            context,
                            message: 'Error al enviar código. Inténtalo más tarde.',
                            variant: 'error',
                          );
                        }
                      },
                      icon: LucideIcons.send,
                    ),
                  ] else ...[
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
                    const SizedBox(height: Spacing.md),
                    AppTextInput(
                      label: 'Nueva contraseña',
                      placeholder: '••••••••',
                      icon: LucideIcons.lock,
                      secureTextEntry: true,
                      value: _newPassword,
                      onChanged: (val) {
                        setState(() {
                          _newPassword = val;
                        });
                      },
                    ),
                    const SizedBox(height: Spacing.md),
                    AppTextInput(
                      label: 'Confirmar contraseña',
                      placeholder: '••••••••',
                      icon: LucideIcons.lock,
                      secureTextEntry: true,
                      value: _confirmPassword,
                      onChanged: (val) {
                        setState(() {
                          _confirmPassword = val;
                        });
                      },
                    ),
                    const SizedBox(height: Spacing.xl),
                    AppButton(
                      title: 'Guardar contraseña',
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
                        if (_newPassword.length < 6) {
                          showCustomSnackBar(
                            context,
                            message: 'La contraseña debe tener al menos 6 caracteres',
                            variant: 'error',
                          );
                          return;
                        }
                        if (_newPassword != _confirmPassword) {
                          showCustomSnackBar(
                            context,
                            message: 'Las contraseñas no coinciden',
                            variant: 'error',
                          );
                          return;
                        }

                        final success = await appData.resetPassword(
                          _email.trim(),
                          codeTrim,
                          _newPassword,
                        );

                        if (success && mounted) {
                          showCustomSnackBar(
                            context,
                            message: 'Contraseña restablecida con éxito. Ya puedes iniciar sesión.',
                            variant: 'success',
                          );
                          Navigator.pop(context); // Return to login screen
                        } else if (mounted) {
                          showCustomSnackBar(
                            context,
                            message: 'Código incorrecto. Revisa que coincida con el codigo enviado a tu correo.',
                            variant: 'error',
                          );
                        }
                      },
                      icon: LucideIcons.circle_check,
                    ),
                  ],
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
