import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/profile/domain/repos/profile_repo.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_states.dart';
import 'package:spendly/features/storage/domain/storage_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileCubit extends Cubit<ProfileStates> {
  final ProfileRepo profileRepo;
  final StorageRepo storageRepo;

  ProfileCubit({required this.profileRepo, required this.storageRepo})
    : super(ProfileInitial());

  // fetch user profile using repo
  Future<void> fetchUserProfile(String uid) async {
    try {
      emit(ProfileInitial());
      emit(ProfileLoading());

      final user = await profileRepo.fetchUserProfile(uid);

      if (user != null) {
        emit(ProfileLoaded(user));
        debugPrint(user.toString());
      } else {
        emit(ProfileError("User not found"));
      }
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  //update bio and or profile image
  Future<void> updateProfile({
    required String uid,
    String? newBio,
    Uint8List? imageWebBytes,
    String? imageMobilePath,
  }) async {
    emit(ProfileLoading());

    try {
      //fetch current profile first
      final currentUser = await profileRepo.fetchUserProfile(uid);

      if (currentUser == null) {
        emit(ProfileError("Failed to fetch user for profile update"));
        return;
      }

      //profile picture update
      String? imageDownloadUrl;
      if (imageWebBytes != null || imageMobilePath != null) {
        //for mobile
        if (imageMobilePath != null) {
          imageDownloadUrl = await storageRepo.uploadProfileImageMobile(
            imageMobilePath,
            uid,
          );
        } else if (imageWebBytes != null) {
          imageDownloadUrl = await storageRepo.uploadProfileImageWeb(
            imageWebBytes,
            uid,
          );
        }
        if (imageDownloadUrl == null) {
          emit(ProfileError("Failed to upload image"));
          return;
        }
      }

      //update new profile
      final updatedProfile = currentUser.copyWith(
        newBio: newBio ?? currentUser.bio,
        newProfileImage: imageDownloadUrl ?? currentUser.profileImage,
      );

      //update in repo
      await profileRepo.updateProfile(updatedProfile);

      //re-fetch the updated profile
      await fetchUserProfile(uid);
    } catch (e) {
      emit(ProfileError("Error updating profile: $e"));
    }
  }


  Future<void> deleteProfile({
    required String uid,
  }) async {
    emit(ProfileLoading());

    try {
      // 1️⃣ delete profile row
      await profileRepo.deleteProfile(uid);

      // 2️⃣ (opzionale ma consigliato) delete user expenses
      await Supabase.instance.client
          .from('expenses')
          .delete()
          .eq('user_id', uid);

      // 3️⃣ logout user
      await Supabase.instance.client.auth.signOut();

      emit(ProfileDeleted());
    } catch (e) {
      emit(ProfileError("Error deleting profile: $e"));
    }
  }


  void resetProfile() {
    emit(ProfileInitial());
  }
}
