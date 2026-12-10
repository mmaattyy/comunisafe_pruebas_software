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
import '../services/api_service.dart';
import 'register_screen.dart';
import 'email_verification_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _email = '';
  String _password = '';
  bool _rememberMe = false;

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
                    'ComuniSafe',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bienvenido a tu comunidad. Reporta, conecta y visibiliza lo que importa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: Spacing.xl),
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
                  const SizedBox(height: Spacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: _rememberMe,
                            activeColor: colors.primary,
                            onChanged: (val) {
                              setState(() {
                                _rememberMe = val ?? false;
                              });
                            },
                          ),
                          Text(
                            'Recordar sesión',
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ForgotPasswordScreen(),
                            ),
                          );
                        },
                        child: Text(
                          '¿Olvidaste?',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.xl),
                  AppButton(
                    title: 'Iniciar sesión',
                    loading: appData.isLoading,
                    onPressed: () async {
                      if (_email.isEmpty || _password.isEmpty) {
                        showCustomSnackBar(
                          context,
                          message: 'Por favor, ingresa tu correo y contraseña',
                          variant: 'error',
                        );
                        return;
                      }
                      final emailTrim = _email.trim();
                      final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                      if (!emailRegExp.hasMatch(emailTrim)) {
                        showCustomSnackBar(
                          context,
                          message: 'Por favor, ingresa un correo electrónico con formato válido',
                          variant: 'error',
                        );
                        return;
                      }
                      final result = await appData.login(
                        email: emailTrim,
                        password: _password,
                        rememberMe: _rememberMe,
                      );
                      if (result == LoginResult.success && mounted) {
                        showCustomSnackBar(
                          context,
                          message: '¡Sesión iniciada correctamente!',
                          variant: 'success',
                        );
                      } else if (result == LoginResult.unverifiedEmail && mounted) {
                        showCustomSnackBar(
                          context,
                          message: 'Su correo no está verificado. Verifíquelo ahora.',
                          variant: 'warning',
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EmailVerificationScreen(email: emailTrim),
                          ),
                        );
                      } else if (result == LoginResult.incorrectCredentials && mounted) {
                        showCustomSnackBar(
                          context,
                          message: 'Correo o contraseña incorrectos',
                          variant: 'error',
                        );
                      } else if (mounted) {
                        showCustomSnackBar(
                          context,
                          message: 'Error de conexión o de servidor',
                          variant: 'error',
                        );
                      }
                    },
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
                          '¿No tienes cuenta todavía?',
                          style: TextStyle(color: colors.textMuted, fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RegisterScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'Regístrate aquí',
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
