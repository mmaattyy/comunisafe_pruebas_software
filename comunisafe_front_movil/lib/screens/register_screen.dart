import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/utils.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_input.dart';
import 'email_verification_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String _fullName = '';
  String _email = '';
  String _password = '';
  String _confirmPassword = '';
  bool _acceptedTerms = true;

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.arrow_left, color: colors.primary, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Volver',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Spacing.xl),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'Crear cuenta',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Súmate a tu comunidad y empieza a participar desde hoy.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Spacing.xl),
                  AppTextInput(
                    label: 'Nombre completo',
                    placeholder: 'Juan Pérez',
                    icon: LucideIcons.user,
                    capitalization: TextCapitalization.words,
                    value: _fullName,
                    onChanged: (val) {
                      setState(() {
                        _fullName = val;
                      });
                    },
                  ),
                  const SizedBox(height: Spacing.md),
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
                  const SizedBox(height: Spacing.md),
                  AppTextInput(
                    label: 'Contraseña',
                    placeholder: '••••••••',
                    icon: LucideIcons.lock,
                    secureTextEntry: true,
                    value: _password,
                    onChanged: (val) {
                      setState(() {
                        _password = val;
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
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _acceptedTerms = !_acceptedTerms;
                      });
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _acceptedTerms ? LucideIcons.square_check : LucideIcons.square,
                          color: _acceptedTerms ? colors.primary : colors.textMuted,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Acepto los términos de uso y entiendo que este prototipo está pensado para la presentación inicial del proyecto.',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Spacing.xl),
                  AppButton(
                    title: 'Crear cuenta',
                    loading: appData.isLoading,
                    onPressed: _acceptedTerms
                        ? () async {
                            final nameTrim = _fullName.trim();
                            final emailTrim = _email.trim();
                            if (nameTrim.isEmpty ||
                                emailTrim.isEmpty ||
                                _password.isEmpty ||
                                _confirmPassword.isEmpty) {
                              showCustomSnackBar(
                                context,
                                message: 'Por favor, completa todos los campos',
                                variant: 'error',
                              );
                              return;
                            }
                            
                            // Validate full name (letters and spaces only)
                            final nameRegExp = RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$');
                            if (!nameRegExp.hasMatch(nameTrim)) {
                              showCustomSnackBar(
                                context,
                                message: 'El nombre completo solo debe contener letras y espacios',
                                variant: 'error',
                              );
                              return;
                            }

                            // Validate email format
                            final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                            if (!emailRegExp.hasMatch(emailTrim)) {
                              showCustomSnackBar(
                                context,
                                message: 'Por favor, ingresa un correo electrónico con formato válido',
                                variant: 'error',
                              );
                              return;
                            }

                            // Validate password length
                            if (_password.length < 6) {
                              showCustomSnackBar(
                                context,
                                message: 'La contraseña debe tener al menos 6 caracteres',
                                variant: 'error',
                              );
                              return;
                            }

                            // Validate passwords match
                            if (_password != _confirmPassword) {
                              showCustomSnackBar(
                                context,
                                message: 'Las contraseñas no coinciden',
                                variant: 'error',
                              );
                              return;
                            }

                            final success = await appData.register(
                              fullName: nameTrim,
                              email: emailTrim,
                              password: _password,
                            );
                            if (success && mounted) {
                              showCustomSnackBar(
                                context,
                                message: '¡Cuenta creada con éxito! Por favor verifica tu correo.',
                                variant: 'success',
                              );
                              // Redirige directamente a la verificación de email pasando el correo registrado
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => EmailVerificationScreen(email: emailTrim),
                                ),
                              );
                            } else if (mounted) {
                              showCustomSnackBar(
                                context,
                                message: 'El correo ya está registrado o hay un error de conexión',
                                variant: 'error',
                              );
                            }
                          }
                        : () {},
                    icon: LucideIcons.arrow_right,
                  ),
                  const SizedBox(height: Spacing.xl),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(Spacing.lg),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '¿Ya tienes cuenta?',
                          style: TextStyle(color: colors.textMuted, fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Text(
                            'Inicia sesión',
                            style: TextStyle(
                              color: colors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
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
