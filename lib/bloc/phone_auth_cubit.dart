import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:machine_test/services/auth_service.dart';

class PhoneAuthState {
  final bool isLoading;
  final bool otpSent;
  final bool isVerified;
  final String phone;
  final String otp;
  final String? verificationId;
  final String? errorMessage;
  final String? infoMessage;

  const PhoneAuthState({
    this.isLoading = false,
    this.otpSent = false,
    this.isVerified = false,
    this.phone = '',
    this.otp = '',
    this.verificationId,
    this.errorMessage,
    this.infoMessage,
  });

  PhoneAuthState copyWith({
    bool? isLoading,
    bool? otpSent,
    bool? isVerified,
    String? phone,
    String? otp,
    String? verificationId,
    String? errorMessage,
    String? infoMessage,
    bool clearError = false,
    bool clearInfo = false,
  }) {
    return PhoneAuthState(
      isLoading: isLoading ?? this.isLoading,
      otpSent: otpSent ?? this.otpSent,
      isVerified: isVerified ?? this.isVerified,
      phone: phone ?? this.phone,
      otp: otp ?? this.otp,
      verificationId: verificationId ?? this.verificationId,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

class PhoneAuthCubit extends Cubit<PhoneAuthState> {
  PhoneAuthCubit() : super(const PhoneAuthState());

  void setPhone(String value) => emit(
    state.copyWith(
      phone: value,
      clearError: true,
      clearInfo: true,
      isVerified: false,
    ),
  );

  void setOtp(String value) => emit(
    state.copyWith(
      otp: value,
      clearError: true,
      clearInfo: true,
      isVerified: false,
    ),
  );

  void clearTransientState() => emit(
    state.copyWith(clearError: true, clearInfo: true, isVerified: false),
  );

  Future<void> sendOtp() async {
    final phone = state.phone.trim();
    if (phone.isEmpty) {
      emit(state.copyWith(errorMessage: 'Phone is required'));
      return;
    }
    if (!RegExp(r'^\+\d{8,15}$').hasMatch(phone)) {
      emit(state.copyWith(errorMessage: 'Use +CountryCodeNumber (E.164)'));
      return;
    }

    emit(state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    await AuthService.instance.sendOtp(
      phoneNumber: phone,
      codeSent: (verificationId) {
        emit(
          state.copyWith(
            isLoading: false,
            otpSent: true,
            verificationId: verificationId,
            infoMessage: 'OTP sent',
            clearError: true,
          ),
        );
      },
      onError: (msg) {
        emit(
          state.copyWith(isLoading: false, errorMessage: msg, clearInfo: true),
        );
      },
      autoVerifiedAndSignedIn: () {
        emit(
          state.copyWith(
            isLoading: false,
            isVerified: true,
            clearError: true,
            clearInfo: true,
          ),
        );
      },
    );
  }

  Future<void> verifyOtp() async {
    final otp = state.otp.trim();
    if (!state.otpSent || state.verificationId == null) {
      emit(state.copyWith(errorMessage: 'Request OTP again.'));
      return;
    }
    if (otp.isEmpty) {
      emit(state.copyWith(errorMessage: 'OTP required'));
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      emit(state.copyWith(errorMessage: 'OTP must be 6 digits'));
      return;
    }

    emit(state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      await AuthService.instance.verifyOtp(
        verificationId: state.verificationId!,
        smsCode: otp,
      );
      emit(
        state.copyWith(
          isLoading: false,
          isVerified: true,
          clearError: true,
          clearInfo: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: AuthService.instance.friendlyAuthError(e),
        ),
      );
    }
  }
}
