import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repository/profile_repository.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository profileRepository;

  ProfileBloc({required this.profileRepository}) : super(const ProfileState()) {
    on<LoadProfile>(_onLoadProfile);
    on<ProfileSubmitted>(_onProfileSubmitted);
    on<UploadProfilePicture>(_onUploadProfilePicture); // <-- Yeh naya event register kiya
  }

  Future<void> _onLoadProfile(LoadProfile event, Emitter<ProfileState> emit) async {
    if (state.status == ProfileStatus.success && state.name.isNotEmpty) {
      return;
    }

    emit(state.copyWith(status: ProfileStatus.loading));
    try {
      final data = await profileRepository.fetchUserProfile();

      emit(state.copyWith(
        status: ProfileStatus.success,
        name: data['name'] ?? "Rider",
        email: data['email'] ?? "",
        phoneNumber: data['phoneNumber'] ?? "",
        city: data['city'] ?? "",
        bikeModel: data['bikeModel'] ?? "",
        profilePicUrl: data['profilePicUrl'] ?? "", // <-- Yeh line add ki hai taaki pic load ho sake
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onProfileSubmitted(ProfileSubmitted event, Emitter<ProfileState> emit) async {
    emit(state.copyWith(status: ProfileStatus.updating));
    try {
      await profileRepository.updateUserProfile(
        phoneNumber: event.phoneNumber,
        city: event.city,
        bikeModel: event.bikeModel,
      );

      emit(state.copyWith(
        status: ProfileStatus.success,
        phoneNumber: event.phoneNumber,
        city: event.city,
        bikeModel: event.bikeModel,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  // --- NAYA HANDLER: Image Upload Karne Ke Liye ---
  Future<void> _onUploadProfilePicture(UploadProfilePicture event, Emitter<ProfileState> emit) async {
    emit(state.copyWith(status: ProfileStatus.uploading));
    try {
      // Repository se image upload karwa kar download URL le rahe hain
      final String downloadUrl = await profileRepository.uploadProfilePicture(event.imagePath);

      emit(state.copyWith(
        status: ProfileStatus.success,
        profilePicUrl: downloadUrl, // State mein URL update ho jayega
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }
}