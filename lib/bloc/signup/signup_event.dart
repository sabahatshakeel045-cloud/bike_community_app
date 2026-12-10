import 'package:equatable/equatable.dart';

abstract class SignUpEvent extends Equatable {
  const SignUpEvent();

  @override
  List<Object?> get props => [];
}

class SignUpNameChanged extends SignUpEvent {
  final String name;
  const SignUpNameChanged({required this.name});

  @override
  List<Object?> get props => [name];
}

class SignUpEmailChanged extends SignUpEvent {
  final String email;
  const SignUpEmailChanged({required this.email});

  @override
  List<Object?> get props => [email];
}

class SignUpPasswordChanged extends SignUpEvent {
  final String password;
  const SignUpPasswordChanged({required this.password});

  @override
  List<Object?> get props => [password];
}

class SignUpPhoneChanged extends SignUpEvent {
  final String phone;
  const SignUpPhoneChanged({required this.phone});

  @override
  List<Object?> get props => [phone];
}

class SignUpCityChanged extends SignUpEvent {
  final String city;
  const SignUpCityChanged({required this.city});

  @override
  List<Object?> get props => [city];
}

class SignUpSubmitted extends SignUpEvent {
  const SignUpSubmitted();
}