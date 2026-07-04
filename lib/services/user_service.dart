import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Original method - Save user data to Firestore after sign up (basic)
  Future<void> saveUserToFirestore(String fullName, String email) async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'fullName': fullName,
          'email': email,
          'createdAt': DateTime.now(),
          'campusCredits': 0.0,
          'profileImage': '',
          'role': 'student',
          'phone': '',
        });
        print('User data saved to Firestore');
      }
    } catch (e) {
      print('Error saving user: $e');
      throw e;
    }
  }

  // Updated method - Save user with role, phone number, and optional additional data
  Future<void> saveUserToFirestoreWithRole(
    String fullName,
    String email,
    String phone,
    String role, {
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        final Map<String, dynamic> userData = {
          'uid': user.uid,
          'fullName': fullName,
          'email': email,
          'phone': phone,
          'role': role,
          'createdAt': DateTime.now(),
          'campusCredits': 0.0,
          'profileImage': '',
          'emailVerified': false,
          'isActive': true,
          'createdAtTimestamp': FieldValue.serverTimestamp(),
          'roles': [role], // Single role as list for compatibility
        };

        if (additionalData != null) {
          userData.addAll(additionalData);
          userData['roleData'] = {role: additionalData};
        }

        await _firestore.collection('users').doc(user.uid).set(userData);
        print('User data with role saved to Firestore');
      }
    } catch (e) {
      print('Error saving user with role: $e');
      throw e;
    }
  }

  // ==================== MULTIPLE ROLES SUPPORT (NEW) ====================

  /// Save user with multiple roles (Student + Delivery একসাথে)
  Future<void> saveUserWithMultipleRoles({
    required String userId,
    required String fullName,
    required String email,
    required String phone,
    required String universityName,
    required List<String> roles,
    required Map<String, dynamic> roleData,
    required String currentRole,
  }) async {
    try {
      final Map<String, dynamic> userData = {
        'uid': userId,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'universityName': universityName,
        'roles': roles,
        'roleData': roleData,
        'currentRole': currentRole,
        'createdAt': DateTime.now(),
        'createdAtTimestamp': FieldValue.serverTimestamp(),
        'campusCredits': 0.0,
        'profileImage': '',
        'emailVerified': false,
        'isActive': true,
      };

      // Role-specific fields for backward compatibility
      if (roles.contains('student')) {
        userData['role'] = 'student';
        if (roleData.containsKey('student')) {
          userData['studentId'] = roleData['student']['studentId'];
          userData['department'] = roleData['student']['department'];
          userData['hallName'] = roleData['student']['hallName'];
        }
      }

      if (roles.contains('vendor')) {
        userData['role'] = 'vendor';
        if (roleData.containsKey('vendor')) {
          userData['businessLicense'] = roleData['vendor']['businessLicense'];
          userData['shopName'] = roleData['vendor']['shopName'];
          userData['shopAddress'] = roleData['vendor']['shopAddress'];
          userData['vendorStatus'] = roleData['vendor']['vendorStatus'];
        }
      }

      if (roles.contains('delivery')) {
        if (!roles.contains('student')) {
          userData['role'] = 'delivery';
        }
        if (roleData.containsKey('delivery')) {
          userData['deliveryStudentId'] = roleData['delivery']['studentId'];
          userData['vehicleType'] = roleData['delivery']['vehicleType'];
          userData['deliveryStatus'] = roleData['delivery']['deliveryStatus'];
        }
      }

      await _firestore.collection('users').doc(userId).set(userData);
      print('✅ User saved with multiple roles: $roles');
    } catch (e) {
      print('❌ Error saving user with multiple roles: $e');
      throw Exception('Failed to save user: $e');
    }
  }

  /// Switch user role (Student ↔ Delivery)
  Future<void> switchUserRole(String newRole) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      DocumentSnapshot doc =
          await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) throw Exception('User not found');

      List<dynamic> roles = doc.get('roles') ?? [];

      if (!roles.contains(newRole)) {
        throw Exception('User does not have $newRole role');
      }

      await _firestore.collection('users').doc(user.uid).update({
        'currentRole': newRole,
        'updatedAt': DateTime.now(),
        'updatedAtTimestamp': FieldValue.serverTimestamp(),
      });

      print('✅ Switched to role: $newRole');
    } catch (e) {
      print('❌ Error switching role: $e');
      throw Exception('Failed to switch role: $e');
    }
  }

  /// Get user's current role
  Future<String> getCurrentRole() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return 'student';

      DocumentSnapshot doc =
          await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) return 'student';

      return doc.get('currentRole') ?? 'student';
    } catch (e) {
      print('Error getting current role: $e');
      return 'student';
    }
  }

  /// Get user's all roles
  Future<List<String>> getUserRoles() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return ['student'];

      DocumentSnapshot doc =
          await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) return ['student'];

      List<dynamic> roles = doc.get('roles') ?? ['student'];
      return roles.cast<String>();
    } catch (e) {
      print('Error getting user roles: $e');
      return ['student'];
    }
  }

  /// Check if user has a specific role
  Future<bool> hasRole(String role) async {
    try {
      List<String> roles = await getUserRoles();
      return roles.contains(role);
    } catch (e) {
      return false;
    }
  }

  // ==================== EXISTING METHODS ====================

  Future<void> updateUserVarsityName(String varsityName) async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('users').doc(user.uid).update({
          'varsityName': varsityName,
        });
        print('Varsity name updated successfully');
      }
    } catch (e) {
      print('Error updating varsity name: $e');
      throw e;
    }
  }

  Future<Map<String, dynamic>?> getCurrentUserData() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc =
            await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          return doc.data() as Map<String, dynamic>;
        }
      }
      return null;
    } catch (e) {
      print('Error getting user: $e');
      return null;
    }
  }

  Future<bool> updateUserProfile({
    String? fullName,
    String? phone,
    String? profileImageUrl,
    String? varsityName,
  }) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return false;

      Map<String, dynamic> updateData = {};
      if (fullName != null) updateData['fullName'] = fullName;
      if (phone != null) updateData['phone'] = phone;
      if (profileImageUrl != null) updateData['profileImage'] = profileImageUrl;
      if (varsityName != null) updateData['varsityName'] = varsityName;
      updateData['updatedAt'] = DateTime.now();

      await _firestore.collection('users').doc(user.uid).update(updateData);
      print('User profile updated');
      return true;
    } catch (e) {
      print('Error updating profile: $e');
      return false;
    }
  }

  Future<String?> uploadProfileImage(File imageFile) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return null;

      final ref = _storage.ref().child('profile_images/${user.uid}.jpg');
      await ref.putFile(imageFile);
      String downloadUrl = await ref.getDownloadURL();

      await _firestore.collection('users').doc(user.uid).update({
        'profileImage': downloadUrl,
      });

      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  Future<void> updateCredits(double amount) async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('users').doc(user.uid).update({
          'campusCredits': FieldValue.increment(amount),
        });
      }
    } catch (e) {
      print('Error updating credits: $e');
    }
  }

  Future<double> getUserCredits() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc =
            await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          return (doc.data() as Map<String, dynamic>)['campusCredits'] ?? 0.0;
        }
      }
      return 0.0;
    } catch (e) {
      print('Error getting credits: $e');
      return 0.0;
    }
  }

  Future<bool> updateUserRole(String newRole) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return false;

      await _firestore.collection('users').doc(user.uid).update({
        'role': newRole,
        'roleUpdatedAt': DateTime.now(),
      });
      print('User role updated to: $newRole');
      return true;
    } catch (e) {
      print('Error updating role: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: role)
          .get();

      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('Error getting users by role: $e');
      return [];
    }
  }

  Future<bool> isEmailRegistered(String email) async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Error checking email: $e');
      return false;
    }
  }

  Future<bool> deleteUserAccount() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return false;

      await _firestore.collection('users').doc(user.uid).delete();

      try {
        await _storage.ref().child('profile_images/${user.uid}.jpg').delete();
      } catch (e) {
        print('No profile image to delete');
      }

      await user.delete();
      print('User account deleted successfully');
      return true;
    } catch (e) {
      print('Error deleting account: $e');
      return false;
    }
  }
}
