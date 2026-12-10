import 'package:equatable/equatable.dart';

enum SignUpStatus { initial, loading, success, failure }

class SignUpState extends Equatable {
  final String name;
  final String email;
  final String password;
  final String phone;
  final String city;
  final SignUpStatus status;
  final String? errorMessage;

  const SignUpState({
    this.name = '',
    this.email = '',
    this.password = '',
    this.phone = '',
    this.city = '',
    this.status = SignUpStatus.initial,
    this.errorMessage,
  });

  SignUpState copyWith({
    String? name,
    String? email,
    String? password,
    String? phone,
    String? city,
    SignUpStatus? status,
    String? Function()? errorMessage,
  }) {
    return SignUpState(
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      status: status ?? this.status,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [name, email, password, phone, city, status, errorMessage];
}