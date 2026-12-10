import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repository/auth_repository.dart';
import 'login_event.dart';
import 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final AuthRepository _authRepository;

  LoginBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const LoginState()) {
    on<EmailChanged>(_emailChanged);
    on<PasswordChanged>(_passwordChanged);
    on<LoginSubmitted>(_loginSubmitted);
  }

  void _emailChanged(EmailChanged event, Emitter<LoginState> emit) {
    emit(state.copyWith(
      email: event.email,
      status: LoginStatus.initial,
      errorMessage: () => null,
    ));
  }

  void _passwordChanged(PasswordChanged event, Emitter<LoginState> emit) {
    emit(state.copyWith(
      password: event.password,
      status: LoginStatus.initial,
      errorMessage: () => null,
    ));
  }

  Future<void> _loginSubmitted(
      LoginSubmitted event,
      Emitter<LoginState> emit,
      ) async {
    if (state.email.trim().isEmpty || state.password.trim().isEmpty) {
      emit(state.copyWith(
        status: LoginStatus.failure,
        errorMessage: () => 'Email and password cannot be empty.',
      ));
      return;
    }

    emit(state.copyWith(
      status: LoginStatus.loading,
      errorMessage: () => null,
    ));

    try {
      // Fix 1: '_authRepository.signIn' call (pehle 'signInWithEmail' tha)
      await _authRepository.signIn(
        email: state.email.trim(),
        password: state.password.trim(),
      );
      emit(state.copyWith(status: LoginStatus.success));
    } catch (e) {
      // Fix 2: AuthRepository ka formatted custom exception catch karega
      emit(
        state.copyWith(
          status: LoginStatus.failure,
          errorMessage: () => e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }
}