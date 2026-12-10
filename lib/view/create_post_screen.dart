import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:video_player/video_player.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../bloc/post/post_bloc.dart';
import '../bloc/post/post_event.dart';
import '../bloc/post/post_state.dart';
import '../core/theme/app_colors.dart';

class CreatePostScreen extends StatefulWidget {
  final String? userId;
  final String? username;
  final String? city;

  const CreatePostScreen({
    super.key,
    this.userId,
    this.username,
    this.city,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  File? _imageFile;
  File? _videoFile;
  VideoPlayerController? _videoPlayerController;

  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _currentUsername = '';
  String _currentCity = '';
  String _currentUserId = '';
  String _profileImageUrl = '';
  bool _isLoadingUser = true;
  bool _isUploadingStory = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Video ki pehchan (bare/chote akshar dono chalenge)
  bool _isVideoPath(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.mp4') ||
        p.endsWith('.mov') ||
        p.endsWith('.3gp') ||
        p.endsWith('.mkv') ||
        p.endsWith('.webm');
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _currentUserId = user.uid;

      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (!mounted) return;

        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>?;
          setState(() {
            _currentUsername = data?['name'] ?? user.displayName ?? 'Biker';
            _currentCity = data?['city'] ?? 'Pakistan';
            _profileImageUrl = data?['profilePicUrl'] ?? user.photoURL ?? '';
            _isLoadingUser = false;
          });
        } else {
          setState(() {
            _currentUsername = user.displayName ?? 'Biker';
            _currentCity = 'Pakistan';
            _profileImageUrl = user.photoURL ?? '';
            _isLoadingUser = false;
          });
        }
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _currentUsername = user.displayName ?? 'Biker';
          _currentCity = 'Pakistan';
          _profileImageUrl = user.photoURL ?? '';
          _isLoadingUser = false;
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _videoFile = null;
        _videoPlayerController?.dispose();
        _videoPlayerController = null;
      });
    }
  }

  Future<void> _pickVideo() async {
    final pickedFile = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );
    if (pickedFile != null) {
      setState(() {
        _videoFile = File(pickedFile.path);
        _imageFile = null;

        _videoPlayerController?.dispose();
        _videoPlayerController = VideoPlayerController.file(_videoFile!)
          ..initialize().then((_) {
            if (mounted) {
              setState(() {});
              _videoPlayerController!.setLooping(true);
              _videoPlayerController!.play();
            }
          });
      });
    }
  }

  Future<void> _pickAndUploadStory() async {
    final XFile? storyMedia = await _picker.pickMedia();

    if (storyMedia != null) {
      setState(() {
        _isUploadingStory = true;
      });

      try {
        String mediaUrl = await _uploadMediaToCloudinary(File(storyMedia.path));
        String mediaType = _isVideoPath(storyMedia.path) ? 'video' : 'image';

        await FirebaseFirestore.instance.collection('stories').add({
          'userId': _currentUserId,
          'userName': _currentUsername,
          'userProfilePic': _profileImageUrl,
          'mediaUrl': mediaUrl,
          'mediaType': mediaType,
          'createdAt': FieldValue.serverTimestamp(),
          'viewers': [],
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Story uploaded successfully!')),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to upload story: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isUploadingStory = false;
          });
        }
      }
    }
  }

  Future<String> _uploadMediaToCloudinary(File file) async {
    const String cloudName = 'h2izk0zy';
    const String uploadPreset = 'stories_preset';

    bool isVideo = _isVideoPath(file.path);
    String resourceType = isVideo ? 'video' : 'image';

    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload');

    var request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    var response = await request.send();

    if (response.statusCode == 200) {
      var responseData = await response.stream.bytesToString();
      var jsonMap = json.decode(responseData);
      return jsonMap['secure_url'];
    } else {
      throw Exception('Failed to upload media to Cloudinary');
    }
  }

  void _showMediaSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('Select Media Type', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image, color: AppColors.primary),
              title: const Text('Upload Photo', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam, color: AppColors.primary),
              title: const Text('Upload Video', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                _pickVideo();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _captionController.dispose();
    _videoPlayerController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Create Post / Story',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            tooltip: 'Add Story',
            onPressed: _isUploadingStory ? null : _pickAndUploadStory,
          ),
        ],
      ),
      body: _isLoadingUser
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : BlocConsumer<PostBloc, PostState>(
        listener: (context, state) {
          if (state.status == PostStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Post uploaded successfully!', style: TextStyle(color: AppColors.textOnPrimary, fontWeight: FontWeight.bold)),
                backgroundColor: AppColors.primary,
              ),
            );
            Navigator.pop(context);
          } else if (state.status == PostStatus.error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // "Share to your Story" card
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.surfaceLight,
                        backgroundImage: _profileImageUrl.isNotEmpty
                            ? NetworkImage(_profileImageUrl)
                            : null,
                        child: _profileImageUrl.isEmpty
                            ? const Icon(Icons.two_wheeler_rounded, color: AppColors.primary, size: 24)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Share to your Story',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Disappears after 24h',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textOnPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _isUploadingStory ? null : _pickAndUploadStory,
                        child: _isUploadingStory
                            ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: AppColors.textOnPrimary, strokeWidth: 2),
                        )
                            : const Text(
                          '+ Add Story',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textOnPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Media picker box
                GestureDetector(
                  onTap: _showMediaSourceDialog,
                  child: Container(
                    height:
                    (_imageFile == null && _videoFile == null) ? 220 : 320,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    child: (_imageFile == null && _videoFile == null)
                        ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.crop_square_rounded,
                          size: 52,
                          color: AppColors.primary,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Select bike photo or video',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    )
                        : _imageFile != null
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.file(
                        _imageFile!,
                        width: double.infinity,
                        height: 320,
                        fit: BoxFit.cover,
                      ),
                    )
                        : ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: _videoPlayerController != null &&
                          _videoPlayerController!.value.isInitialized
                          ? SizedBox.expand(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: _videoPlayerController!
                                .value.size.width,
                            height: _videoPlayerController!
                                .value.size.height,
                            child: VideoPlayer(
                                _videoPlayerController!),
                          ),
                        ),
                      )
                          : const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primary),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Caption TextField
                TextField(
                  controller: _captionController,
                  maxLines: 4,
                  style: const TextStyle(color: AppColors.textPrimary),
                  cursorColor: AppColors.primary,
                  decoration: InputDecoration(
                    hintText: 'Write a caption about your ride...',
                    hintStyle: const TextStyle(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
                const SizedBox(height: 28),

                // Share Post Button
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                    ),
                    onPressed: state.status == PostStatus.loading
                        ? null
                        : () {
                      if (_imageFile == null && _videoFile == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Please select an image or video first')),
                        );
                        return;
                      }
                      if (_captionController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Please write a caption')),
                        );
                        return;
                      }

                      BlocProvider.of<PostBloc>(context).add(
                        SubmitPostEvent(
                          imageFile: _imageFile,
                          videoFile: _videoFile,
                          caption: _captionController.text.trim(),
                          username: _currentUsername,
                          city: _currentCity,
                          userId: _currentUserId,
                          profileImageUrl: _profileImageUrl,
                        ),
                      );
                    },
                    child: state.status == PostStatus.loading
                        ? const CircularProgressIndicator(color: AppColors.textOnPrimary)
                        : const Text(
                      'Share Post',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textOnPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}