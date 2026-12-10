import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repository/auth_repository.dart';
import 'signup_event.dart';
import 'signup_state.dart';

class SignUpBloc extends Bloc<SignUpEvent, SignUpState> {
  final AuthRepository _authRepository;

  SignUpBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const SignUpState()) {
    on<SignUpNameChanged>(_onNameChanged);
    on<SignUpEmailChanged>(_onEmailChanged);
    on<SignUpPasswordChanged>(_onPasswordChanged);
    on<SignUpPhoneChanged>(_onPhoneChanged);
    on<SignUpCityChanged>(_onCityChanged);
    on<SignUpSubmitted>(_onSignUpSubmitted);
  }

  void _onNameChanged(SignUpNameChanged event, Emitter<SignUpState> emit) {
    emit(state.copyWith(
      name: event.name,
      status: SignUpStatus.initial,
      errorMessage: () => null, // Reset error
    ));
  }

  void _onEmailChanged(SignUpEmailChanged event, Emitter<SignUpState> emit) {
    emit(state.copyWith(
      email: event.email,
      status: SignUpStatus.initial,
      errorMessage: () => null, // Reset error
    ));
  }

  void _onPasswordChanged(SignUpPasswordChanged event, Emitter<SignUpState> emit) {
    emit(state.copyWith(
      password: event.password,
      status: SignUpStatus.initial,
      errorMessage: () => null, // Reset error
    ));
  }

  void _onPhoneChanged(SignUpPhoneChanged event, Emitter<SignUpState> emit) {
    emit(state.copyWith(
      phone: event.phone,
      status: SignUpStatus.initial,
      errorMessage: () => null, // Reset error
    ));
  }

  void _onCityChanged(SignUpCityChanged event, Emitter<SignUpState> emit) {
    emit(state.copyWith(
      city: event.city,
      status: SignUpStatus.initial,
      errorMessage: () => null, // Reset error
    ));
  }

  Future<void> _onSignUpSubmitted(
      SignUpSubmitted event,
      Emitter<SignUpState> emit,
      ) async {
    // Basic validation
    if (state.name.trim().isEmpty ||
        state.email.trim().isEmpty ||
        state.password.trim().isEmpty) {
      emit(state.copyWith(
        status: SignUpStatus.failure,
        errorMessage: () => 'Please fill in all required fields.',
      ));
      return;
    }

    if (state.password.trim().length < 6) {
      emit(state.copyWith(
        status: SignUpStatus.failure,
        errorMessage: () => 'Password must be at least 6 characters long.',
      ));
      return;
    }

    // Set loading state & clear old errors before firing API call
    emit(state.copyWith(
      status: SignUpStatus.loading,
      errorMessage: () => null,
    ));

    try {
      await _authRepository.signUp(
        name: state.name.trim(),
        email: state.email.trim(),
        password: state.password.trim(),
        phone: state.phone.trim(),
        city: state.city.trim(),
      );
      emit(state.copyWith(status: SignUpStatus.success));
    } catch (e) {
      emit(state.copyWith(
        status: SignUpStatus.failure,
        errorMessage: () => e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }
}