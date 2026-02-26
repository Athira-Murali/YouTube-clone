import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:machine_test/bloc/email_auth_cubit.dart';
import 'package:machine_test/view/home/home_page.dart';
import 'package:machine_test/view/widgets/theme_toggle_button.dart';

class EmailAuthPage extends StatefulWidget {
  const EmailAuthPage({super.key});

  @override
  State<EmailAuthPage> createState() => _EmailAuthPageState();
}

class _EmailAuthPageState extends State<EmailAuthPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  static final RegExp _emailRegex = RegExp(
    r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$',
  );

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(email)) return 'Enter a valid email';
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Password is required';
    if (password.length < 6) return 'Minimum 6 characters';
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value != _passwordController.text) return 'Passwords do not match';
    return null;
  }

  void _submitForm(BuildContext context, EmailAuthState state) {
    final cubit = context.read<EmailAuthCubit>();
    cubit.setEmail(_emailController.text.trim());
    cubit.setPassword(_passwordController.text);
    if (!state.isLogin) {
      cubit.setConfirmPassword(_confirmPasswordController.text);
    }

    final valid = _formKey.currentState?.validate() == true;
    if (!valid) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }
    cubit.submit();
  }

  Future<void> _openPasswordRecoverySheet(
    BuildContext context,
    String initialEmail,
  ) async {
    final formKey = GlobalKey<FormState>();
    final emailController = TextEditingController(text: initialEmail);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Password recovery',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'Enter your account email',
                  ),
                  validator: (value) {
                    final email = (value ?? '').trim();
                    if (email.isEmpty) return 'Email is required';
                    final valid = RegExp(
                      r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$',
                    ).hasMatch(email);
                    if (!valid) return 'Enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (formKey.currentState?.validate() != true) return;
                      final cubit = context.read<EmailAuthCubit>();
                      final email = emailController.text.trim();
                      cubit.setEmail(email);
                      cubit.sendPasswordResetForEmail(email);
                      Navigator.of(sheetContext).pop();
                    },
                    child: const Text('Send reset link'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EmailAuthCubit(),
      child: BlocConsumer<EmailAuthCubit, EmailAuthState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage ||
            previous.isSuccess != current.isSuccess ||
            previous.infoMessage != current.infoMessage ||
            previous.isRecoverySent != current.isRecoverySent,
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Colors.red,
              ),
            );
            context.read<EmailAuthCubit>().clearTransientState();
          }
          if (state.infoMessage != null) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.infoMessage!)));
            context.read<EmailAuthCubit>().clearTransientState();
          }
          if (state.isSuccess) {
            context.read<EmailAuthCubit>().clearTransientState();
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const HomePage()),
              (route) => false,
            );
          }
        },
        builder: (context, state) {
          if (_emailController.text != state.email) {
            _emailController.text = state.email;
          }
          return Scaffold(
            backgroundColor: const Color(0xFFF0F2F5),
            body: SafeArea(
              child: Stack(
                children: [
                  Container(
                    height: 260,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1778F2), Color(0xFF165EDB)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Theme(
                      data: Theme.of(
                        context,
                      ).copyWith(iconTheme: const IconThemeData(color: Colors.white)),
                      child: const ThemeToggleButton(),
                    ),
                  ),
                  Form(
                    key: _formKey,
                    autovalidateMode: _autovalidateMode,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/icons/icons.png',
                                width: 84,
                                height: 84,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 12),
                           
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22000000),
                                    blurRadius: 20,
                                    offset: Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _emailController,
                                    decoration: const InputDecoration(
                                      labelText: "Email",
                                      hintText: "Enter your email",
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    validator: _validateEmail,
                                    onChanged: context
                                        .read<EmailAuthCubit>()
                                        .setEmail,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _passwordController,
                                    decoration: InputDecoration(
                                      labelText: "Password",
                                      border: const OutlineInputBorder(),
                                      suffixIcon: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            _isPasswordVisible =
                                                !_isPasswordVisible;
                                          });
                                        },
                                        icon: Icon(
                                          _isPasswordVisible
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                        ),
                                      ),
                                    ),
                                    obscureText: !_isPasswordVisible,
                                    textInputAction: state.isLogin
                                        ? TextInputAction.done
                                        : TextInputAction.next,
                                    validator: _validatePassword,
                                    onChanged: context
                                        .read<EmailAuthCubit>()
                                        .setPassword,
                                    onFieldSubmitted: (_) {
                                      if (state.isLogin) {
                                        _submitForm(context, state);
                                      }
                                    },
                                  ),
                                  if (!state.isLogin) ...[
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _confirmPasswordController,
                                      decoration: InputDecoration(
                                        labelText: "Confirm Password",
                                        border: const OutlineInputBorder(),
                                        suffixIcon: IconButton(
                                          onPressed: () {
                                            setState(() {
                                              _isConfirmPasswordVisible =
                                                  !_isConfirmPasswordVisible;
                                            });
                                          },
                                          icon: Icon(
                                            _isConfirmPasswordVisible
                                                ? Icons.visibility_off_rounded
                                                : Icons.visibility_rounded,
                                          ),
                                        ),
                                      ),
                                      obscureText: !_isConfirmPasswordVisible,
                                      textInputAction: TextInputAction.done,
                                      validator: _validateConfirmPassword,
                                      onChanged: context
                                          .read<EmailAuthCubit>()
                                          .setConfirmPassword,
                                      onFieldSubmitted: (_) =>
                                          _submitForm(context, state),
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF1877F2,
                                        ),
                                      ),
                                      onPressed: state.isLoading
                                          ? null
                                          : () => _submitForm(context, state),
                                      child: state.isLoading
                                          ? const SizedBox(
                                              height: 22,
                                              width: 22,
                                              child:
                                                  CircularProgressIndicator(
                                                    strokeWidth: 2.4,
                                                    color: Colors.white,
                                                  ),
                                            )
                                          : Text(
                                              state.isLogin
                                                  ? "Log in"
                                                  : "Create account",
                                            ),
                                    ),
                                  ),
                                  if (state.isLogin)
                                    TextButton(
                                      onPressed: state.isLoading
                                          ? null
                                          : () => _openPasswordRecoverySheet(
                                              context,
                                              _emailController.text,
                                            ),
                                      child: const Text("Forgot password?"),
                                    ),
                                  const Divider(height: 24),
                                  OutlinedButton(
                                    onPressed: state.isLoading
                                        ? null
                                        : () {
                                            setState(() {
                                              _autovalidateMode =
                                                  AutovalidateMode.disabled;
                                            });
                                            _confirmPasswordController.clear();
                                            context
                                                .read<EmailAuthCubit>()
                                                .toggleMode();
                                          },
                                    child: Text(
                                      state.isLogin
                                          ? "Create new account"
                                          : "Back to login",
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
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
