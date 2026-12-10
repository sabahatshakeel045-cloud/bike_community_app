import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> fetchUserProfile() async {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("No user logged in!");
    DocumentSnapshot doc = await _firestore.collection('users').doc(currentUser.uid).get();
    if (doc.exists && doc.data() != null) {
      return doc.data() as Map<String, dynamic>;
    } else {
      return {
        'name': currentUser.displayName ?? "Rider",
        'email': currentUser.email ?? "",
        'phoneNumber': currentUser.phoneNumber ?? "",
        'city': "",
        'bikeModel': "",
        'profilePicUrl': "",
      };
    }
  }

  Future<void> updateUserProfile({
    String? name,
    String? phoneNumber,
    String? city,
    String? bikeModel,
  }) async {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("No user logged in!");
    Map<String, dynamic> updateData = {};

    if (name != null) updateData['name'] = name;
    if (phoneNumber != null) updateData['phoneNumber'] = phoneNumber;
    if (city != null) updateData['city'] = city;
    if (bikeModel != null) updateData['bikeModel'] = bikeModel;

    await _firestore.collection('users').doc(currentUser.uid).set(
      updateData,
      SetOptions(merge: true),
    );
  }

  Future<String> uploadProfilePicture(String imagePath) async {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("No user logged in!");

    File imageFile = File(imagePath);

    final cloudName = 'h2izk0zy';
    final uploadPreset = 'my_rider_preset';

    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    final response = await request.send();

    // Response ko pehle string mein convert kar rahe hain taaki success ya error dono readable hon
    final responseData = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      final jsonMap = json.decode(responseData);
      String downloadUrl = jsonMap['secure_url'];

      await _firestore.collection('users').doc(currentUser.uid).set({
        'profilePicUrl': downloadUrl,
      }, SetOptions(merge: true));

      return downloadUrl;
    } else {
      throw Exception("Cloudinary Error (${response.statusCode}): $responseData");
    }
  }
}