import 'package:spendly/features/auth/domain/entities/app_user.dart';

class ProfileUser extends AppUser {
  final String bio;
  final String profileImage;
  final DateTime? date;

  ProfileUser({
    required super.uid,
    required super.email,
    required super.name,
    required super.surname,
    required super.role,
    required super.family,
    required this.bio,
    required this.profileImage,
    super.familyName,
    required super.member,
    required super.fcmToken,
    this.date,
  });

  // method to update profile user
  ProfileUser copyWith({String? newBio, String? newProfileImage}) {
    return ProfileUser(
      uid: uid,
      email: email,
      name: name,
      surname: surname,
      role: role,
      family: family,
      bio: newBio ?? bio,
      profileImage: newProfileImage ?? profileImage,
      familyName: familyName,
      member: member,
      fcmToken: fcmToken,
      date: date
    );
  }

  //conver user -> json
  @override
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'surname': surname,
      'role': role,
      'family': family,
      'bio': bio,
      'profile_image': profileImage,
      'familyName': familyName,
      'created_at' : date
    };
  }

  //convert json -> profile user
  factory ProfileUser.fromJson(Map<String, dynamic> json) {
    return ProfileUser(
      uid: json['id'],
      email: json['email'],
      name: json['name'],
      surname: json['surname'],
      role: json['role'],
      family: json['family'],
      bio: json['bio'] ?? '',
      profileImage: json['profile_image'] ?? '',
      familyName: json['familyName'],
      member: json['member'],
      fcmToken: json['fcmToken'],
      date: DateTime.parse(json['created_at'] ),
    );
  }
}
