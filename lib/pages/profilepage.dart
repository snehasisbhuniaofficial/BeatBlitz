import 'dart:io';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:music_streaming_app/main.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;
import 'package:music_streaming_app/models/user.dart';
import 'package:music_streaming_app/pages/changepassword.dart';
import 'package:music_streaming_app/pages/dashboard.dart';
import 'package:music_streaming_app/pages/playingscreen.dart';
import 'package:music_streaming_app/pages/splash_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore: must_be_immutable
class ProfilePage extends StatefulWidget {
  Users user;
  ProfilePage(this.user, {super.key});

  @override
  State<ProfilePage> createState() => ProfilePageState(user);
}

class ProfilePageState extends State<ProfilePage> {
  Users user;

  late final TextEditingController idController;
  late final TextEditingController nameController;
  late final TextEditingController emailController;
  late final TextEditingController phoneController;
  String? photoUrl;

  String? editingField;
  bool _isUpdating = false;
  bool _isUploadingPhoto = false;

  ProfilePageState(this.user) {
    idController = TextEditingController(text: user.id);
    nameController = TextEditingController(text: user.name);
    emailController = TextEditingController(text: user.email);
    phoneController = TextEditingController(text: user.phone);
    photoUrl = user.image;
  }

  Future<void> signOut(BuildContext context) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: LoadingAnimationWidget.fourRotatingDots(
            color: Colors.green,
            size: 60,
          ),
        ),
      ),
    );

    try {
      await Future.delayed(const Duration(seconds: 2));
      Navigator.of(context).pop();
      AwesomeDialog(
        // ignore: use_build_context_synchronously
        context: context,
        dismissOnBackKeyPress: false,
        dismissOnTouchOutside: false,
        dialogType: DialogType.question,
        animType: AnimType.bottomSlide,
        title: "Logout",
        desc: "Do you really want to logout?",
        btnOkText: "Yes, Logout",
        btnCancelText: "Cancel",
        btnOkColor: Colors.red,
        btnCancelColor: Colors.grey,
        btnCancelOnPress: () {},
        btnOkOnPress: () async {
          PlayingScreenState.isPlayerInitialized = false;
          PlayingScreenState.beforeid = 0;
          PlayingScreenState.beforeindex = 0;
          player.dispose();
          globalclass.isPlayer = false;
          var sharedPref = await SharedPreferences.getInstance();
          DashboardController controller = Get.put(DashboardController());
          sharedPref.clear();
          controller.currentIndex.value = 0;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const SplashScreen()),
            (Route<dynamic> route) => false,
          );
        },
      ).show();
    } catch (e) {
      Navigator.of(context).pop();
      AwesomeDialog(
        // ignore: use_build_context_synchronously
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.bottomSlide,
        title: "Error",
        desc: "Something went wrong while logging out.",
        btnOkOnPress: () {},
      ).show();
    }
  }

  Future<void> updateField(String field, String newValue) async {
    final client = Supabase.instance.client;
    var sharedPref = await SharedPreferences.getInstance();

    if (newValue.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please enter the $field you want to update.")),
      );
      return;
    }

    String currentValue;
    switch (field) {
      case 'name':
        currentValue = user.name;
        break;
      case 'email':
        currentValue = user.email;
        break;
      case 'phone':
        currentValue = user.phone;
        break;
      default:
        currentValue = '';
    }

    if (newValue.trim() == currentValue.trim()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("No changes made.")));
      return;
    }

    setState(() => _isUpdating = true);

    try {
      if (field == 'email') {
        final exists = await client
            .from('Users')
            .select()
            .eq('email', newValue)
            .neq('id', user.id)
            .maybeSingle();

        if (exists != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Email already exists.")),
          );
          return;
        }
      }

      if (field == 'phone') {
        final exists = await client
            .from('Users')
            .select()
            .eq('phone', newValue)
            .neq('id', user.id)
            .maybeSingle();

        if (exists != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Phone number already exists.")),
          );
          return;
        }
      }

      await client.from('Users').update({field: newValue}).eq('id', user.id);

      switch (field) {
        case 'name':
          user.name = newValue;
          sharedPref.setString('name', newValue);
          break;
        case 'email':
          user.email = newValue;
          sharedPref.setString('email', newValue);
          break;
        case 'phone':
          user.phone = newValue;
          sharedPref.setString('phone', newValue);
          break;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "${field[0].toUpperCase()}${field.substring(1)} updated successfully!",
          ),
        ),
      );

      setState(() {
        editingField = null;
      });
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  File? _selectedImage;

  void _showImagePickerDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Select Image Source"),
        content: const Text("Choose an option to update your profile picture."),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await _pickImage(ImageSource.camera).whenComplete(() {
                if (_selectedImage != null) {
                  _showPreviewDialog();
                }
              });
            },
            icon: const Icon(Icons.camera_alt, color: Colors.green),
            label: const Text("Camera"),
          ),
          TextButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await _pickImage(ImageSource.gallery).whenComplete(() {
                if (_selectedImage != null) {
                  _showPreviewDialog();
                }
              });
            },
            icon: const Icon(Icons.photo, color: Colors.blue),
            label: const Text("Gallery"),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 50,
      );
      if (picked != null) {
        final tempImage = File(picked.path);
        setState(() {
          _selectedImage = tempImage;
        });
      }
    } catch (error) {
      debugPrint(error.toString());
    }
  }

  void _showPreviewDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Preview"),
        content: _selectedImage != null
            ? Image.file(_selectedImage!, height: 200)
            : const Text("No image selected"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _selectedImage = null);
            },
            child: const Text("Cancel", style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              if (_selectedImage != null) {
                await _uploadImage(_selectedImage!);
              }
            },
            child: const Text("Upload"),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadImage(File file) async {
    try {
      setState(() => _isUploadingPhoto = true);

      final client = Supabase.instance.client;
      final ext = file.path.split('.').last;
      final fileName =
          "${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext";

      await client.storage.from('user').upload(fileName, file);

      final imageUrl = client.storage.from('user').getPublicUrl(fileName);

      if (user.image != null &&
          user.image!.isNotEmpty &&
          !user.image!.contains("default")) {
        final oldPath = Uri.parse(user.image!).pathSegments.last;
        await client.storage.from('user').remove([oldPath]);
      }

      await client.from('Users').update({'photo': imageUrl}).eq('id', user.id);

      var sharedPref = await SharedPreferences.getInstance();
      sharedPref.setString('photo', imageUrl);

      setState(() {
        user.image = imageUrl;
        photoUrl = imageUrl;
        _selectedImage = null;
      });

      Fluttertoast.showToast(msg: "Profile photo updated successfully!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Error uploading image: $e");
    } finally {
      setState(() => _isUploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isLargeScreen ? 32 : 20,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Profile",
                style: TextStyle(
                  fontSize: isLargeScreen ? 28 : 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.center,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        InkWell(
                          onTap: () async {
                            if (photoUrl != null && photoUrl!.isNotEmpty) {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FullImageView(
                                    imageUrl: photoUrl!,
                                    userId: user.id,
                                  ),
                                ),
                              );

                              if (result != null && result is String) {
                                var sharedPref =
                                    await SharedPreferences.getInstance();
                                setState(() {
                                  photoUrl = result.toString();
                                  user.image = result.toString();
                                  sharedPref.setString(
                                    'photo',
                                    result.toString(),
                                  );
                                });
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.green, width: 3),
                            ),
                            child: CircleAvatar(
                              radius: screenWidth * 0.15 > 80
                                  ? 80
                                  : screenWidth * 0.15,
                              backgroundColor: Colors.white,
                              child: ClipOval(
                                child: CachedNetworkImage(
                                  imageUrl: photoUrl ?? '',
                                  imageBuilder: (context, imageProvider) =>
                                      Container(
                                        decoration: BoxDecoration(
                                          image: DecorationImage(
                                            image: imageProvider,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                  placeholder: (context, url) =>
                                      const CircularProgressIndicator(),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.error),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: InkWell(
                            onTap: () {
                              _showImagePickerDialog();
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    blurRadius: 3,
                                    color: Colors.black26,
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.camera_alt, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_isUploadingPhoto)
                      Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField("User ID", idController, readOnly: true),
              const SizedBox(height: 16),
              _buildEditableField(
                "Name",
                nameController,
                field: 'name',
                originalValue: user.name,
              ),
              const SizedBox(height: 16),
              _buildEditableField(
                "Mobile",
                phoneController,
                field: 'phone',
                originalValue: user.phone,
              ),
              const SizedBox(height: 16),
              _buildEditableField(
                "Email ID",
                emailController,
                field: 'email',
                originalValue: user.email,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ChangePasswordPage(email: user.email.toString()),
                        ),
                      );
                    },
                    child: Text(
                      "Change Password ?",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => signOut(context),
                  icon: const Icon(Icons.logout),
                  label: Text(
                    "Logout",
                    style: TextStyle(
                      fontSize: isLargeScreen ? 18 : 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      vertical: isLargeScreen ? 18 : 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    required bool readOnly,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF1E1E1E),
            hintText: label,
            hintStyle: const TextStyle(color: Colors.grey),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditableField(
    String label,
    TextEditingController controller, {
    required String field,
    required String originalValue,
  }) {
    final isEditing = editingField == field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                readOnly: !isEditing,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Color(0xFF1E1E1E),
                  hintText: label,
                  hintStyle: const TextStyle(color: Colors.grey),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (!isEditing)
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.white),
                onPressed: () => setState(() => editingField = field),
              )
            else ...[
              _isUpdating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : TextButton(
                      onPressed: () =>
                          updateField(field, controller.text.trim()),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.green,
                      ),
                      child: const Text('Save'),
                    ),
              const SizedBox(width: 4),
              TextButton(
                onPressed: () {
                  setState(() {
                    controller.text = originalValue;
                    editingField = null;
                  });
                },
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class FullImageView extends StatefulWidget {
  final String imageUrl;
  final String userId;

  const FullImageView({
    super.key,
    required this.imageUrl,
    required this.userId,
  });

  @override
  State<FullImageView> createState() => _FullImageViewState();
}

class _FullImageViewState extends State<FullImageView> {
  final client = Supabase.instance.client;
  final String defaultImage =
      "https://vjqrhwqrnzypbmnmwjbi.supabase.co/storage/v1/object/public/user/default_image.png";

  bool _isDeleting = false;

  Future<void> _deleteProfilePhoto() async {
    try {
      setState(() => _isDeleting = true);

      if (!widget.imageUrl.contains("default_image.png")) {
        final fileName = Uri.parse(widget.imageUrl).pathSegments.last;
        await client.storage.from('user').remove([fileName]);
      }

      await client
          .from('Users')
          .update({'photo': defaultImage})
          .eq('id', widget.userId);

      Fluttertoast.showToast(msg: "Profile photo deleted!");

      if (mounted) {
        Navigator.pop(context, defaultImage);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error deleting photo: $e");
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Profile Photo"),
        content: const Text(
          "Are you sure you want to delete your profile photo?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteProfilePhoto();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Visibility(
            visible: !_isDeleting && widget.imageUrl != defaultImage,
            child: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _confirmDelete,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              child: CachedNetworkImage(
                imageUrl: widget.imageUrl,
                placeholder: (context, url) =>
                    const CircularProgressIndicator(color: Colors.white),
                errorWidget: (context, url, error) =>
                    const Icon(Icons.error, color: Colors.white),
              ),
            ),
          ),
          if (_isDeleting)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }
}
