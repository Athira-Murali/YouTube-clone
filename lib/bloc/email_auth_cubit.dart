import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:machine_test/services/auth_service.dart';

class EmailAuthState {
  final bool isLogin;
  final bool isLoading;
  final bool isSuccess;
  final bool isRecoverySent;
  final String email;
  final String password;
  final String confirmPassword;
  final String? errorMessage;
  final String? infoMessage;

  const EmailAuthState({
    this.isLogin = true,
    this.isLoading = false,
    this.isSuccess = false,
    this.isRecoverySent = false,
    this.email = '',
    this.password = '',
    this.confirmPassword = '',
    this.errorMessage,
    this.infoMessage,
  });

  EmailAuthState copyWith({
    bool? isLogin,
    bool? isLoading,
    bool? isSuccess,
    bool? isRecoverySent,
    String? email,
    String? password,
    String? confirmPassword,
    String? errorMessage,
    String? infoMessage,
    bool clearError = false,
    bool clearInfo = false,
  }) {
    return EmailAuthState(
      isLogin: isLogin ?? this.isLogin,
      isLoading: isLoading ?? this.isLoading,
      isSuccess: isSuccess ?? this.isSuccess,
      isRecoverySent: isRecoverySent ?? this.isRecoverySent,
      email: email ?? this.email,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

class EmailAuthCubit extends Cubit<EmailAuthState> {
  EmailAuthCubit() : super(const EmailAuthState());

  static final RegExp _emailRegex = RegExp(
    r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$',
  );

  void setEmail(String value) =>
      emit(state.copyWith(email: value, clearError: true));

  void setPassword(String value) =>
      emit(state.copyWith(password: value, clearError: true));

  void setConfirmPassword(String value) =>
      emit(state.copyWith(confirmPassword: value, clearError: true));

  void toggleMode() => emit(
    state.copyWith(
      isLogin: !state.isLogin,
      isSuccess: false,
      isRecoverySent: false,
      clearError: true,
      clearInfo: true,
      confirmPassword: '',
    ),
  );

  void clearTransientState() => emit(
    state.copyWith(
      isSuccess: false,
      isRecoverySent: false,
      clearError: true,
      clearInfo: true,
    ),
  );

  Future<void> submit() async {
    final email = state.email.trim();
    final password = state.password;
    final confirmPassword = state.confirmPassword;

    if (email.isEmpty) {
      emit(state.copyWith(errorMessage: 'Email is required'));
      return;
    }
    if (!_emailRegex.hasMatch(email)) {
      emit(state.copyWith(errorMessage: 'Enter a valid email'));
      return;
    }
    if (password.isEmpty) {
      emit(state.copyWith(errorMessage: 'Password is required'));
      return;
    }
    if (password.length < 6) {
      emit(state.copyWith(errorMessage: 'Minimum 6 characters'));
      return;
    }
    if (!state.isLogin &&
        !RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{6,}$').hasMatch(password)) {
      emit(
        state.copyWith(
          errorMessage:
              'Password must include at least one letter and one number',
        ),
      );
      return;
    }
    if (!state.isLogin && confirmPassword != password) {
      emit(state.copyWith(errorMessage: 'Passwords do not match'));
      return;
    }

    emit(
      state.copyWith(
        isLoading: true,
        isSuccess: false,
        isRecoverySent: false,
        clearError: true,
        clearInfo: true,
      ),
    );
    try {
      if (state.isLogin) {
        await AuthService.instance.signInWithEmail(email, password);
      } else {
        await AuthService.instance.signUpWithEmail(email, password);
      }
      emit(
        state.copyWith(
          isLoading: false,
          isSuccess: true,
          clearError: true,
          clearInfo: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: AuthService.instance.friendlyAuthError(e),
          clearInfo: true,
        ),
      );
    }
  }

  Future<void> sendPasswordReset() => sendPasswordResetForEmail(state.email);

  Future<void> sendPasswordResetForEmail(String rawEmail) async {
    final email = rawEmail.trim();
    if (email.isEmpty) {
      emit(state.copyWith(errorMessage: 'Enter your email first'));
      return;
    }
    if (!_emailRegex.hasMatch(email)) {
      emit(state.copyWith(errorMessage: 'Enter a valid email'));
      return;
    }

    emit(state.copyWith(email: email, clearError: true));

    emit(
      state.copyWith(
        isLoading: true,
        isRecoverySent: false,
        clearError: true,
        clearInfo: true,
      ),
    );
    try {
      await AuthService.instance.sendPasswordResetEmail(email);
      emit(
        state.copyWith(
          isLoading: false,
          isRecoverySent: true,
          infoMessage: 'Password reset email sent.',
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          isRecoverySent: false,
          errorMessage: AuthService.instance.friendlyAuthError(e),
          clearInfo: true,
        ),
      );
    }
  }
}
