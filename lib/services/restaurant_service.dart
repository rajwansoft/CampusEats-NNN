import 'package:cloud_firestore/cloud_firestore.dart';

class RestaurantService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==========================
  // GET ALL VENDORS (APPROVED)
  // ==========================
  Stream<List<Map<String, dynamic>>> getVendors() {
    return _firestore
        .collection('vendors')
        .where('vendorStatus', isEqualTo: 'approved')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['shopName'] ?? 'Unknown Restaurant',
          'location': data['shopAddress'] ?? 'Campus Area',
          'category': data['category'] ?? 'All',
          'rating': data['rating']?.toString() ?? '4.0',
          'reviews': data['reviews']?.toString() ?? '0',
          'time': data['deliveryTime'] ?? '20 min',
          'distance': data['distance'] ?? '500m',
          'price': '৳${data['avgPrice'] ?? '200'}',
          'imageColor': _getColorFromString(data['shopName'] ?? ''),
          'image': data['image'] ?? '',
          'isOpen': data['isOpen'] ?? true,
        };
      }).toList();
    });
  }

  // ==========================
  // GET VENDORS BY CATEGORY
  // ==========================
  Stream<List<Map<String, dynamic>>> getVendorsByCategory(String category) {
    return _firestore
        .collection('vendors')
        .where('vendorStatus', isEqualTo: 'approved')
        .where('category', isEqualTo: category)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['shopName'] ?? 'Unknown Restaurant',
          'location': data['shopAddress'] ?? 'Campus Area',
          'category': data['category'] ?? 'All',
          'rating': data['rating']?.toString() ?? '4.0',
          'reviews': data['reviews']?.toString() ?? '0',
          'time': data['deliveryTime'] ?? '20 min',
          'distance': data['distance'] ?? '500m',
          'price': '৳${data['avgPrice'] ?? '200'}',
          'imageColor': _getColorFromString(data['shopName'] ?? ''),
          'image': data['image'] ?? '',
          'isOpen': data['isOpen'] ?? true,
        };
      }).toList();
    });
  }

  // ==========================
  // GET CATEGORIES FROM FIRESTORE
  // ==========================
  Stream<List<String>> getCategories() {
    return _firestore
        .collection('categories')
        .orderBy('name')
        .snapshots()
        .map((snapshot) {
      final List<String> categories = ['All'];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        categories.add(data['name'] ?? '');
      }
      return categories;
    });
  }

  // ==========================
  // GET FEATURED VENDORS
  // ==========================
  Stream<List<Map<String, dynamic>>> getFeaturedVendors() {
    return _firestore
        .collection('vendors')
        .where('vendorStatus', isEqualTo: 'approved')
        .where('isFeatured', isEqualTo: true)
        .limit(5)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['shopName'] ?? 'Unknown Restaurant',
          'location': data['shopAddress'] ?? 'Campus Area',
          'category': data['category'] ?? 'All',
          'rating': data['rating']?.toString() ?? '4.0',
          'reviews': data['reviews']?.toString() ?? '0',
          'time': data['deliveryTime'] ?? '20 min',
          'distance': data['distance'] ?? '500m',
          'price': '৳${data['avgPrice'] ?? '200'}',
          'imageColor': _getColorFromString(data['shopName'] ?? ''),
          'image': data['image'] ?? '',
          'isOpen': data['isOpen'] ?? true,
        };
      }).toList();
    });
  }

  // ==========================
  // GET SINGLE VENDOR BY ID
  // ==========================
  Future<Map<String, dynamic>?> getVendorById(String vendorId) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection('vendors').doc(vendorId).get();

      if (!doc.exists) return null;

      final data = doc.data() as Map<String, dynamic>;
      return {
        'id': doc.id,
        'name': data['shopName'] ?? 'Unknown Restaurant',
        'location': data['shopAddress'] ?? 'Campus Area',
        'category': data['category'] ?? 'All',
        'rating': data['rating']?.toString() ?? '4.0',
        'reviews': data['reviews']?.toString() ?? '0',
        'time': data['deliveryTime'] ?? '20 min',
        'distance': data['distance'] ?? '500m',
        'price': '৳${data['avgPrice'] ?? '200'}',
        'imageColor': _getColorFromString(data['shopName'] ?? ''),
        'image': data['image'] ?? '',
        'isOpen': data['isOpen'] ?? true,
        'ownerName': data['ownerName'] ?? '',
        'ownerPhone': data['ownerPhone'] ?? '',
        'ownerEmail': data['ownerEmail'] ?? '',
      };
    } catch (e) {
      print('Error getting vendor: $e');
      return null;
    }
  }

  // ==========================
  // GET VENDOR MENU ITEMS
  // ==========================
  Stream<List<Map<String, dynamic>>> getVendorMenu(String vendorId) {
    return _firestore
        .collection('vendors')
        .doc(vendorId)
        .collection('menu')
        .where('available', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
          'price': data['price']?.toString() ?? '0',
          'subtitle': data['subtitle'] ?? '',
          'description': data['description'] ?? '',
          'category': data['category'] ?? '',
          'foodType': data['foodType'] ?? '',
          'available': data['available'] ?? true,
          'image': data['image'] ?? '',
          'vegColor': data['vegColor'] ?? 'red',
        };
      }).toList();
    });
  }

  // ==========================
  // SEARCH VENDORS BY NAME
  // ==========================
  Stream<List<Map<String, dynamic>>> searchVendors(String query) {
    if (query.isEmpty) {
      return getVendors();
    }

    return _firestore
        .collection('vendors')
        .where('vendorStatus', isEqualTo: 'approved')
        .snapshots()
        .map((snapshot) {
      final searchQuery = query.toLowerCase();
      return snapshot.docs
          .map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'name': data['shopName'] ?? 'Unknown Restaurant',
              'location': data['shopAddress'] ?? 'Campus Area',
              'category': data['category'] ?? 'All',
              'rating': data['rating']?.toString() ?? '4.0',
              'reviews': data['reviews']?.toString() ?? '0',
              'time': data['deliveryTime'] ?? '20 min',
              'distance': data['distance'] ?? '500m',
              'price': '৳${data['avgPrice'] ?? '200'}',
              'imageColor': _getColorFromString(data['shopName'] ?? ''),
              'image': data['image'] ?? '',
              'isOpen': data['isOpen'] ?? true,
            };
          })
          .where((vendor) =>
              vendor['name'].toLowerCase().contains(searchQuery) ||
              vendor['category'].toLowerCase().contains(searchQuery))
          .toList();
    });
  }

  // ==========================
  // GET VENDORS BY LOCATION
  // ==========================
  Stream<List<Map<String, dynamic>>> getVendorsByLocation(String location) {
    return _firestore
        .collection('vendors')
        .where('vendorStatus', isEqualTo: 'approved')
        .where('shopAddress', isGreaterThanOrEqualTo: location)
        .where('shopAddress', isLessThanOrEqualTo: '$location\uf8ff')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['shopName'] ?? 'Unknown Restaurant',
          'location': data['shopAddress'] ?? 'Campus Area',
          'category': data['category'] ?? 'All',
          'rating': data['rating']?.toString() ?? '4.0',
          'reviews': data['reviews']?.toString() ?? '0',
          'time': data['deliveryTime'] ?? '20 min',
          'distance': data['distance'] ?? '500m',
          'price': '৳${data['avgPrice'] ?? '200'}',
          'imageColor': _getColorFromString(data['shopName'] ?? ''),
          'image': data['image'] ?? '',
          'isOpen': data['isOpen'] ?? true,
        };
      }).toList();
    });
  }

  // ==========================
  // HELPER: GET COLOR FROM STRING
  // ==========================
  int _getColorFromString(String text) {
    final List<int> colors = [
      0xFFFFB088,
      0xFF76D39A,
      0xFF63D1BE,
      0xFFFFB088,
      0xFF76D39A,
      0xFFFFB088,
      0xFF63D1BE,
      0xFFFFB088,
    ];
    int index = text.length % colors.length;
    return colors[index];
  }

  // ==========================
  // UPDATE VENDOR RATING
  // ==========================
  Future<void> updateVendorRating(String vendorId, double newRating) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection('vendors').doc(vendorId).get();

      if (!doc.exists) return;

      final data = doc.data() as Map<String, dynamic>;
      int currentReviews =
          int.tryParse(data['reviews']?.toString() ?? '0') ?? 0;
      double currentRating =
          double.tryParse(data['rating']?.toString() ?? '0') ?? 0;

      // Calculate new average
      double totalRating = (currentRating * currentReviews) + newRating;
      int newReviews = currentReviews + 1;
      double averageRating = totalRating / newReviews;

      await _firestore.collection('vendors').doc(vendorId).update({
        'rating': averageRating.toStringAsFixed(1),
        'reviews': newReviews.toString(),
      });
    } catch (e) {
      print('Error updating vendor rating: $e');
    }
  }

  // ==========================
  // TOGGLE VENDOR OPEN STATUS
  // ==========================
  Future<void> toggleVendorStatus(String vendorId, bool isOpen) async {
    try {
      await _firestore.collection('vendors').doc(vendorId).update({
        'isOpen': isOpen,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error toggling vendor status: $e');
    }
  }
}
