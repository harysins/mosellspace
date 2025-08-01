import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart'; // For UserCredential
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../constants/app_colors.dart';
import '../services/storage_service.dart';
import 'home_screen.dart';

class SignUpScreen extends StatefulWidget {
  final UserCredential? userCredential; // Optional: for Google sign-up flow

  const SignUpScreen({super.key, this.userCredential});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _cityController = TextEditingController();
  final _neighborhoodController = TextEditingController();

  UserType _selectedUserType = UserType.buyer;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    if (widget.userCredential != null) {
      _nameController.text = widget.userCredential!.user?.displayName ?? '';
      _phoneController.text =
          widget.userCredential!.user?.phoneNumber ??
          widget.userCredential!.user?.email ??
          '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _cityController.dispose();
    _neighborhoodController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
      });
    }
  }

  Future<void> _signUp() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<local_auth.AuthProvider>(
        context,
        listen: false,
      );
      String? photoUrl;

      if (_selectedImage != null && _selectedUserType == UserType.broker) {
        photoUrl = await _storageService.uploadFile(
          _selectedImage!,
          'profile_images/${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
      }

      bool success = false;

      if (widget.userCredential != null) {
        final User? firebaseUser = widget.userCredential!.user;
        if (firebaseUser != null) {
          UserModel newUser = UserModel(
            uid: firebaseUser.uid,
            email: firebaseUser.email ?? _phoneController.text.trim(),
            name: _nameController.text.trim(),
            photoUrl: photoUrl ?? firebaseUser.photoURL,
            userType: _selectedUserType,
            city: _cityController.text.trim(),
            neighborhood: _neighborhoodController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            rating: (_selectedUserType == UserType.broker) ? 0.0 : null,
            ratingCount: (_selectedUserType == UserType.broker) ? 0 : null,
          );
          await _storageService.firestore
              .collection('users')
              .doc(newUser.uid)
              .set(newUser.toMap());
          success = true;
          await authProvider.fetchUserData(newUser.uid);
        }
      } else {
        success = await authProvider.registerWithEmailAndPassword(
          _phoneController.text.trim(),
          _passwordController.text.trim(),
          _nameController.text.trim(),
          _selectedUserType,
          _cityController.text.trim(),
          _neighborhoodController.text.trim(),
          photoUrl: photoUrl,
          phoneNumber: _phoneController.text.trim(),
        );
      }

      if (success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فشل إنشاء الحساب. يرجى المحاولة مرة أخرى.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء حساب جديد'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'أكمل بيانات حسابك',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 32),

                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'الاسم الكامل',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال الاسم الكامل';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف (مع رمز الدولة)',
                    hintText: '+9647xxxxxxxxxx',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال رقم الهاتف';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                if (widget.userCredential == null)
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: 'كلمة السر',
                      prefixIcon: Icon(Icons.lock),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال كلمة السر';
                      }
                      if (value.length < 6) {
                        return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
                      }
                      return null;
                    },
                  ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: 'المدينة',
                    prefixIcon: Icon(Icons.location_city),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال المدينة';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _neighborhoodController,
                  decoration: const InputDecoration(
                    labelText: 'الحي/المنطقة',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال الحي أو المنطقة';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<UserType>(
                  value: _selectedUserType,
                  decoration: const InputDecoration(
                    labelText: 'نوع الحساب',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: UserType.buyer,
                      child: Text('مشتري'),
                    ),
                    DropdownMenuItem(
                      value: UserType.broker,
                      child: Text('سمسار'),
                    ),
                  ],
                  onChanged: (UserType? value) {
                    setState(() {
                      _selectedUserType = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                if (_selectedUserType == UserType.broker)
                  Column(
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: CircleAvatar(
                          radius: 60,
                          backgroundColor: AppColors.lightGrey,
                          backgroundImage: _selectedImage != null
                              ? FileImage(_selectedImage!) as ImageProvider
                              : null,
                          child: _selectedImage == null
                              ? const Icon(
                                  Icons.camera_alt,
                                  size: 40,
                                  color: AppColors.grey,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'صورة شخصية (اختياري للسمسار)',
                        style: TextStyle(color: AppColors.grey),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),

                const SizedBox(height: 24),

                Consumer<local_auth.AuthProvider>(
                  builder: (context, authProvider, child) {
                    return SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: authProvider.isLoading ? null : _signUp,
                        child: authProvider.isLoading
                            ? const CircularProgressIndicator(
                                color: AppColors.white,
                              )
                            : const Text('إنشاء حساب'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'لديك حساب بالفعل؟ تسجيل الدخول',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: 16,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
