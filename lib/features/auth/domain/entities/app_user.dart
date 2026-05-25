/*
import 'package:geolocator/geolocator.dart';

class AppUser {
  final String uid;
  final String email;
  final String name;
  Position? position; 

  AppUser({required this.uid, required this.email, required this.name, this.position});

  // Convert app user -> json
  Map<String, dynamic> toJson() {
    return {'uid': uid, 'email': email, 'name': name, 'position' : position};
  }

  //Convert json -> app user
  factory AppUser.fromJson(Map<String, dynamic> jsonUser) {
    return AppUser(
      uid: jsonUser['uid'],
      email: jsonUser['email'],
      name: jsonUser['name'],
    );
  }
}
*/

class AppUser {
  final String uid;
  final String email;
  final String name;
  final String surname;
  final String role;
  final bool family;
  final String? familyName;
  final int member;
  final String fcmToken;
  final List<String>? memberList;

  AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.surname,
    required this.role,
    required this.family,
    this.familyName,
    required this.member,
    required this.fcmToken,
    this.memberList,
  });

  // Converti l'AppUser in un formato JSON
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'surname': surname,
      'role': role,
      'family': family,
      'familyName':
          (familyName != null && familyName!.isNotEmpty) ? familyName : null,
      'member': member,
      'fcmToken': fcmToken,
      'memberList': memberList,
    };
  }

  // Converti un JSON in un oggetto AppUser
  factory AppUser.fromJson(Map<String, dynamic> jsonUser) {
    return AppUser(
      uid: jsonUser['id'],
      email: jsonUser['email'],
      name: jsonUser['name'],
      surname: jsonUser['surname'],
      role: jsonUser['role'],
      family: jsonUser['family'],
      familyName: (jsonUser['familyName'] != null &&
              jsonUser['familyName'].toString().isNotEmpty)
          ? jsonUser['familyName']
          : null,
      member: jsonUser['member'],
      fcmToken: jsonUser['fcmToken'],
      memberList: jsonUser['memberList'] != null
          ? List<String>.from(jsonUser['memberList'])
          : <String>[],

    );
  }

}
