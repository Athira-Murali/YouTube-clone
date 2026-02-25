import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:machine_test/bloc/email_auth_cubit.dart';
import 'package:machine_test/view/home/home_page.dart';
import 'package:machine_test/view/widgets/theme_toggle_button.dart';

class EmailAuthPage extends StatelessWidget {
  const EmailAuthPage({super.key});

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
          return Scaffold(
            appBar: AppBar(
              title: Text(state.isLogin ? "Email Login" : "Email Register"),
              actions: const [ThemeToggleButton()],
            ),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                children: [
                  TextField(
                    decoration: const InputDecoration(labelText: "Email"),
                    keyboardType: TextInputType.emailAddress,
                    onChanged: context.read<EmailAuthCubit>().setEmail,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(labelText: "Password"),
                    obscureText: true,
                    onChanged: context.read<EmailAuthCubit>().setPassword,
                  ),
                  const SizedBox(height: 12),
                  if (!state.isLogin)
                    TextField(
                      decoration: const InputDecoration(
                        labelText: "Confirm Password",
                      ),
                      obscureText: true,
                      onChanged: context
                          .read<EmailAuthCubit>()
                          .setConfirmPassword,
                    ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: state.isLoading
                        ? null
                        : () => context.read<EmailAuthCubit>().submit(),
                    child: state.isLoading
                        ? const CircularProgressIndicator()
                        : Text(state.isLogin ? "Login" : "Register"),
                  ),
                  TextButton(
                    onPressed: state.isLoading
                        ? null
                        : () => context.read<EmailAuthCubit>().toggleMode(),
                    child: Text(
                      state.isLogin
                          ? "Create an account"
                          : "Already have an account? Login",
                    ),
                  ),
                  if (state.isLogin)
                    TextButton(
                      onPressed: state.isLoading
                          ? null
                          : () => context
                                .read<EmailAuthCubit>()
                                .sendPasswordReset(),
                      child: const Text("Forgot Password?"),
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
