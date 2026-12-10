import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../bloc/post/post_bloc.dart';
import '../bloc/post/post_event.dart';
import '../core/theme/app_colors.dart';
import '../repository/post_repository.dart';
import 'comment_section.dart';

// Feed ke upar koi aur screen khule to posts ki videos rok deta hai
class FeedVideoGate {
  FeedVideoGate._();

  static final ValueNotifier<bool> feedActive = ValueNotifier<bool>(true);
  static int _covers = 0;

  static void cover() {
    _covers++;
    feedActive.value = false;
  }

  // Wo screen band hone ke baad call karo
  static void uncover() {
    if (_covers > 0) _covers--;
    feedActive.value = _covers == 0;
  }
}

class PostCardWidget extends StatelessWidget {
  final Map<String, dynamic> post;
  final String currentUserId;
  final PostRepository postRepository;
  final String Function(Timestamp?) formatTimeAgo;

  // Ab use nahi hota (naya sheet andar se khulta hai). feed_screen.dart se
  // hata dene ke baad ye parameter yahan se bhi nikal dena.
  final Function(BuildContext, String, String)? onShowCommentBottomSheet;

  const PostCardWidget({
    super.key,
    required this.post,
    required this.currentUserId,
    required this.postRepository,
    required this.formatTimeAgo,
    this.onShowCommentBottomSheet,
  });

  @override
  Widget build(BuildContext context) {
    final postId = post['postId'] ?? '';
    final postUserId = post['userId'] ?? '';
    final List likedBy = post['likedBy'] ?? [];
    final int likesCount = post['likesCount'] ?? 0;
    final bool isLiked = likedBy.contains(currentUserId);

    final String imageUrl = post['imageUrl'] ?? '';
    final String videoUrl = post['videoUrl'] ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header (User info)
          _buildPostHeader(postUserId, context),

          // Caption
          if ((post['caption'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Text(
                post['caption'] ?? '',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          const SizedBox(height: 8),

          // Media container
          if (videoUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _PostVideoPlayerWidget(videoUrl: videoUrl),
              ),
            )
          else if (imageUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  fit: BoxFit.fitWidth,
                ),
              ),
            ),
          const SizedBox(height: 6),

          // Actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    if (currentUserId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please login first to like posts!')),
                      );
                      return;
                    }
                    context.read<PostBloc>().add(
                      ToggleLikeEvent(postId: postId, userId: currentUserId),
                    );
                  },
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    'Like ($likesCount)',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    if (currentUserId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please login first to comment!')),
                      );
                      return;
                    }
                    // Naya Instagram-style comments + replies sheet
                    showCommentsBottomSheet(
                      context: context,
                      postId: postId,
                      postRepository: postRepository,
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline, color: AppColors.textSecondary),
                  label: const Text(
                    'Comment',
                    style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildPostHeader(String postUserId, BuildContext context) {
    if (postUserId.isEmpty) {
      return ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.surfaceLight,
          child: Text(
            post['username'] != null && post['username'].isNotEmpty
                ? post['username'][0].toUpperCase()
                : 'A',
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          post['username'] ?? 'Biker',
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        subtitle: Text(
          post['city'] ?? 'Pakistan',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        trailing: Text(
          formatTimeAgo(post['createdAt']),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      );
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(postUserId).get(),
      builder: (context, userSnapshot) {
        String? profilePic;
        String userCity = post['city'] ?? 'Pakistan';

        if (userSnapshot.hasData && userSnapshot.data!.exists) {
          final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
          profilePic = userData?['profilePicUrl'] ?? userData?['profileImageUrl'];
          if (userData != null && userData.containsKey('city')) {
            userCity = userData['city'] ?? post['city'] ?? 'Pakistan';
          }
        }

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.surfaceLight,
            backgroundImage: (profilePic != null && profilePic.isNotEmpty)
                ? NetworkImage(profilePic) as ImageProvider
                : null,
            child: (profilePic == null || profilePic.isEmpty)
                ? Text(
              post['username'] != null && post['username'].isNotEmpty
                  ? post['username'][0].toUpperCase()
                  : 'A',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            )
                : null,
          ),
          title: Text(
            post['username'] ?? 'Biker',
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          subtitle: Text(
            userCity,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          trailing: Text(
            formatTimeAgo(post['createdAt']),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        );
      },
    );
  }
}

// --- Instagram-Style Video Player: sirf nazar aane par aur Feed samne ho tab chalta hai ---
class _PostVideoPlayerWidget extends StatefulWidget {
  final String videoUrl;

  const _PostVideoPlayerWidget({required this.videoUrl});

  @override
  State<_PostVideoPlayerWidget> createState() => _PostVideoPlayerWidgetState();
}

class _PostVideoPlayerWidgetState extends State<_PostVideoPlayerWidget>
    with AutomaticKeepAliveClientMixin {
  late VideoPlayerController _controller;
  final Key _visibilityKey = UniqueKey();

  bool _isInitialized = false;
  bool _hasError = false;
  bool _isVisible = false;
  bool _userPaused = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    FeedVideoGate.feedActive.addListener(_syncPlayback);

    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _isInitialized = true;
      });
      _controller.setLooping(true);
      _syncPlayback();
    }).catchError((_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    });
  }

  @override
  void dispose() {
    FeedVideoGate.feedActive.removeListener(_syncPlayback);
    _controller.dispose();
    super.dispose();
  }

  void _syncPlayback() {
    if (!mounted || !_isInitialized) return;

    final bool shouldPlay =
        _isVisible && FeedVideoGate.feedActive.value && !_userPaused;

    if (shouldPlay && !_controller.value.isPlaying) {
      _controller.play();
    } else if (!shouldPlay && _controller.value.isPlaying) {
      _controller.pause();
    }
    setState(() {});
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    if (!mounted) return;
    final bool visible = info.visibleFraction >= 0.6;
    if (visible == _isVisible) return;

    _isVisible = visible;
    if (!visible) _userPaused = false;
    _syncPlayback();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    Widget content;

    if (_hasError) {
      content = Container(
        height: 250,
        alignment: Alignment.center,
        color: AppColors.surfaceDark,
        child: const Icon(Icons.error_outline, color: AppColors.textSecondary, size: 40),
      );
    } else if (!_isInitialized) {
      content = Container(
        height: 250,
        alignment: Alignment.center,
        color: AppColors.surfaceDark,
        child: const CircularProgressIndicator(color: AppColors.primary),
      );
    } else {
      content = GestureDetector(
        onTap: () {
          _userPaused = !_userPaused;
          _syncPlayback();
        },
        child: Container(
          width: double.infinity,
          color: AppColors.surfaceDark,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              ),
              if (_userPaused)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    size: 42,
                    color: AppColors.textOnPrimary,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return VisibilityDetector(
      key: _visibilityKey,
      onVisibilityChanged: _onVisibilityChanged,
      child: content,
    );
  }
}