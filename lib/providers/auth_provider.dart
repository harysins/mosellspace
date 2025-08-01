import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _user;
  bool _isLoading = false;
  String? _verificationId; // For phone authentication
  String? _tempPhoneNumber; // To hold phone number during verification

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get verificationId => _verificationId;
  String? get tempPhoneNumber => _tempPhoneNumber;

  // Listen to auth state changes
  void initializeAuthListener() {
    _authService.user.listen((User? firebaseUser) async {
      if (firebaseUser != null) {
        _user = await _authService.getUserData(firebaseUser.uid);
      } else {
        _user = null;
      }
      notifyListeners();
    });
  }

  // Register with Email and Password
  Future<bool> registerWithEmailAndPassword(
    String email,
    String password,
    String name,
    UserType userType,
    String city,
    String neighborhood, {
    String? photoUrl,
    String? phoneNumber,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      UserModel? newUser = await _authService.registerWithEmailAndPassword(
        email,
        password,
        name,
        userType,
        city,
        neighborhood,
        photoUrl: photoUrl,
        phoneNumber: phoneNumber,
      );
      _user = newUser;
      _isLoading = false;
      notifyListeners();
      return newUser != null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print(e.toString());
      return false;
    }
  }

  // Sign in with Email and Password
  Future<bool> signInWithEmailAndPassword(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      UserModel? existingUser = await _authService.signInWithEmailAndPassword(
        email,
        password,
      );
      _user = existingUser;
      _isLoading = false;
      notifyListeners();
      return existingUser != null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print(e.toString());
      return false;
    }
  }

  // Sign in with Google (Initial step, returns UserCredential for further processing)
  Future<UserCredential?> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    try {
      UserCredential? userCredential = await _authService.signInWithGoogle();
      _isLoading = false;
      notifyListeners();
      return userCredential;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print(e.toString());
      return null;
    }
  }

  // Phone authentication - Step 1: Send verification code
  Future<bool> verifyPhoneNumber(String phoneNumber) async {
    _isLoading = true;
    notifyListeners();
    _tempPhoneNumber = phoneNumber; // Store for later use

    try {
      await _authService.verifyPhoneNumber(
        phoneNumber,
        (PhoneAuthCredential credential) async {
          // Auto-retrieval or instant verification
          // This part might not be directly used if we always go to SignUpScreen
          // But it's good to have for completeness
          print("Phone verification completed automatically.");
          // If auto-verified, we still need to go to sign up screen to get user details
          // For now, we just set loading to false and let the flow continue
          _isLoading = false;
          notifyListeners();
        },
        (FirebaseAuthException e) {
          _isLoading = false;
          notifyListeners();
          print("Phone verification failed: ${e.message}");
          // Handle error, e.g., show snackbar
        },
        (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _isLoading = false;
          notifyListeners();
          print(
            "Phone code sent to $phoneNumber. Verification ID: $verificationId",
          );
        },
        (String verificationId) {
          _verificationId = verificationId;
          print("Phone code auto retrieval timeout.");
        },
      );
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print(e.toString());
      return false;
    }
  }

  // Phone authentication - Step 2: Verify SMS code and sign in
  Future<UserCredential?> signInWithPhoneCredential(String smsCode) async {
    if (_verificationId == null) return null;

    _isLoading = true;
    notifyListeners();

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );

      UserCredential? userCredential = await _authService
          .signInWithPhoneCredential(credential);
      _isLoading = false;
      notifyListeners();
      return userCredential;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print(e.toString());
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _authService.signOut();
      _user = null;
      _verificationId = null;
      _tempPhoneNumber = null;
      notifyListeners();
    } catch (e) {
      print(e.toString());
    }
  }

  // Get user data (useful after initial sign-in/sign-up)
  Future<UserModel?> fetchUserData(String uid) async {
    _user = await _authService.getUserData(uid);
    notifyListeners();
    return _user;
  }
}
