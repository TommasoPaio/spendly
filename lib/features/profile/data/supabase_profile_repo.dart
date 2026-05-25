import 'package:spendly/features/profile/domain/entities/profile_user.dart';
import 'package:spendly/features/profile/domain/repos/profile_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseProfileRepo implements ProfileRepo {
  final SupabaseClient supabaseClient = Supabase.instance.client;

  @override
  Future<ProfileUser?> fetchUserProfile(String uid) async {
    try {
      final response = await supabaseClient
          .from('users1')
          .select()
          .eq('id', uid)
          .maybeSingle();

      if (response == null) return null;

      final DateTime? date = response['created_at'] != null
          ? DateTime.parse(response['created_at'])
          : null;

      return ProfileUser(
        uid: uid,
        email: response['email'],
        name: response['name'],
        surname: response['surname'],
        role: response['role'],
        family: response['family'] as bool,
        bio: response['bio'] ?? '',
        profileImage: response['profile_image'] ?? '',
        familyName: response['familyName'],
        member: response['member'] as int,
        fcmToken: response['fcmToken'],
        date: date,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> updateProfile(ProfileUser updatedProfile) async {
    try {
      await supabaseClient
          .from('users1')
          .update({
            'bio': updatedProfile.bio,
            'profile_image': updatedProfile.profileImage,
          })
          .eq('id', updatedProfile.uid);
    } catch (e) {
      throw Exception("Errore aggiornamento profilo: $e");
    }
  }
  
  @override
  Future<void> deleteProfile(String uid) async{
    try {
      await supabaseClient
          .from('users1')
          .delete()
          .eq('id', uid);
    } catch (e) {
      throw Exception("Errore eliminazione profilo: $e");
    }
  }
}
