import 'package:flutter/material.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/app_theme.dart';
import '../home/home_view.dart';
import 'register_view.dart';

/// Tela de autenticação com suporte a e-mail/senha, recuperação de senha e Google Sign-In.
class LoginView extends StatefulWidget {
  final AuthController authController;

  const LoginView({super.key, required this.authController});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Valida o formulário e realiza login via API ou fallback SQLite local.
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await widget.authController.login(
      _emailController.text.trim(),
      _passwordController.text,
    );

    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeView(authController: widget.authController),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.authController.errorMessage ?? 'Falha ao entrar.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  /// Autentica o usuário utilizando a conta Google e sincroniza com o backend.
  Future<void> _handleGoogleLogin() async {
    final success = await widget.authController.signInWithGoogle();
    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeView(authController: widget.authController),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.authController.errorMessage ?? 'Erro no login com Google.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  /// Exibe diálogo modal para redefinição de senha do usuário.
  void _showResetPasswordDialog() {
    final emailCtrl = TextEditingController(text: _emailController.text.trim());
    final newPassCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Redefinir senha'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-mail cadastrado'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Nova senha'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final email = emailCtrl.text.trim();
                final newPass = newPassCtrl.text;
                if (email.isEmpty || newPass.length < 4) return;

                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(dialogContext);
                final ok = await widget.authController.resetPassword(
                  email,
                  newPass,
                );

                navigator.pop();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Senha atualizada com sucesso!'
                          : (widget.authController.errorMessage ??
                              'Erro ao redefinir senha.'),
                    ),
                    backgroundColor:
                        ok ? Colors.green.shade700 : Colors.red.shade700,
                  ),
                );
              },
              child: const Text('Salvar nova senha'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ListenableBuilder(
              listenable: widget.authController,
              builder: (context, _) {
                final loading = widget.authController.isLoading;
                return Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 56,
                        color: AppTheme.primaryBlack,
                        semanticLabel: 'Logotipo do aplicativo Organizai',
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Organizai',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryBlack,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Gerencie suas tarefas e compromissos com geolocalização',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.mutedText),
                      ),
                      const SizedBox(height: 32),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'E-mail',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          if (value == null || !value.contains('@')) {
                            return 'Informe um e-mail válido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Senha',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Mostrar senha'
                                : 'Ocultar senha',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 4) {
                            return 'A senha deve ter pelo menos 4 caracteres';
                          }
                          return null;
                        },
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: loading ? null : _showResetPasswordDialog,
                          child: const Text('Esqueci minha senha'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        button: true,
                        label: 'Entrar na conta',
                        child: ElevatedButton(
                          onPressed: loading ? null : _handleLogin,
                          child: loading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Entrar'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        button: true,
                        label: 'Entrar utilizando conta Google',
                        child: OutlinedButton.icon(
                          onPressed: loading ? null : _handleGoogleLogin,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            side: const BorderSide(color: AppTheme.borderGray),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                          label: const Text('Continuar com Google'),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Ainda não tem conta?'),
                          TextButton(
                            onPressed: loading
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => RegisterView(
                                          authController: widget.authController,
                                        ),
                                      ),
                                    );
                                  },
                            child: const Text('Criar conta'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}