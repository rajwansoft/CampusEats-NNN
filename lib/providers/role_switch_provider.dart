// lib/providers/role_switch_provider.dart
import 'package:flutter/material.dart';

class RoleSwitchProvider extends ChangeNotifier {
  String _currentRole = 'student';
  List<String> _availableRoles = ['student'];

  String get currentRole => _currentRole;
  List<String> get availableRoles => _availableRoles;
  bool get hasMultipleRoles => _availableRoles.length > 1;

  void setUserRoles(List<String> roles) {
    print('========== setUserRoles called ==========');
    print('Received roles: $roles');

    _availableRoles = roles;

    // Priority: delivery > student (as you requested)
    if (roles.contains('delivery')) {
      _currentRole = 'delivery';
      print('✅ Delivery found, currentRole set to: delivery');
    } else if (roles.contains('student')) {
      _currentRole = 'student';
      print('✅ Student found, currentRole set to: student');
    } else if (roles.contains('vendor')) {
      _currentRole = 'vendor';
      print('✅ Vendor found, currentRole set to: vendor');
    }

    print('Final currentRole: $_currentRole');
    print('Available roles: $_availableRoles');
    print('========================================');
    notifyListeners();
  }

  void switchRole() {
    print('========== switchRole called ==========');
    print('Current role before switch: $_currentRole');
    print('Available roles: $_availableRoles');

    if (_availableRoles.length > 1) {
      if (_currentRole == 'student' && _availableRoles.contains('delivery')) {
        _currentRole = 'delivery';
        print('✅ Switched from student to delivery');
      } else if (_currentRole == 'delivery' &&
          _availableRoles.contains('student')) {
        _currentRole = 'student';
        print('✅ Switched from delivery to student');
      }
      print('New currentRole: $_currentRole');
      notifyListeners();
    } else {
      print('❌ Cannot switch - only single role available');
    }
    print('========================================');
  }

  // ✅ New method: Force set current role (doesn't change available roles)
  void forceRole(String role) {
    if (_availableRoles.contains(role)) {
      print('========== forceRole called ==========');
      print('Forcing role from $_currentRole to $role');
      _currentRole = role;
      print('New currentRole: $_currentRole');
      print('======================================');
      notifyListeners();
    } else {
      print(
          '❌ Cannot force role $role - not in available roles: $_availableRoles');
    }
  }

  String getSwitchButtonText() {
    if (_currentRole == 'student') {
      return 'Switch to Delivery';
    } else if (_currentRole == 'delivery') {
      return 'Switch to Student';
    } else {
      return 'Switch Role';
    }
  }

  IconData getSwitchButtonIcon() {
    if (_currentRole == 'student') {
      return Icons.delivery_dining;
    } else if (_currentRole == 'delivery') {
      return Icons.school;
    } else {
      return Icons.swap_horiz;
    }
  }
}
