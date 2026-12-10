import 'package:equatable/equatable.dart';

enum ProfileStatus { initial, loading, success, updating, uploading, error }

class ProfileState extends Equatable {
  final ProfileStatus status;
  final String name;
  final String email;
  final String phoneNumber;
  final String city;
  final String bikeModel;
  final String? profilePicUrl;
  final String errorMessage;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.name = '',
    this.email = '',
    this.phoneNumber = '',
    this.city = '',
    this.bikeModel = '',
    this.profilePicUrl,
    this.errorMessage = '',
  });

  ProfileState copyWith({
    ProfileStatus? status,
    String? name,
    String? email,
    String? phoneNumber,
    String? city,
    String? bikeModel,
    String? profilePicUrl,
    String? errorMessage,
  }) {
    return ProfileState(
      status: status ?? this.status,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      city: city ?? this.city,
      bikeModel: bikeModel ?? this.bikeModel,
      profilePicUrl: profilePicUrl ?? this.profilePicUrl,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, name, email, phoneNumber, city, bikeModel, profilePicUrl, errorMessage];
}