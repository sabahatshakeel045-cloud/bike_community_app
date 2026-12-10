import 'package:equatable/equatable.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class LoadProfile extends ProfileEvent {
  const LoadProfile();
}

class ProfilePhoneChanged extends ProfileEvent {
  final String phoneNumber;
  const ProfilePhoneChanged({required this.phoneNumber});

  @override
  List<Object?> get props => [phoneNumber];
}

class ProfileCityChanged extends ProfileEvent {
  final String city;
  const ProfileCityChanged({required this.city});

  @override
  List<Object?> get props => [city];
}

class ProfileBikeModelChanged extends ProfileEvent {
  final String bikeModel;
  const ProfileBikeModelChanged({required this.bikeModel});

  @override
  List<Object?> get props => [bikeModel];
}

class ProfileSubmitted extends ProfileEvent {
  final String phoneNumber;
  final String city;
  final String bikeModel;

  const ProfileSubmitted({
    required this.phoneNumber,
    required this.city,
    required this.bikeModel,
  });

  @override
  List<Object?> get props => [phoneNumber, city, bikeModel];
}
class UploadProfilePicture extends ProfileEvent {
  final String imagePath;
  const UploadProfilePicture({required this.imagePath});

  @override
  List<Object?> get props => [imagePath];
}