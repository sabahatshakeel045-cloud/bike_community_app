import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:video_player/video_player.dart';
import '../bloc/post/post_bloc.dart';
import '../bloc/post/post_event.dart';
import '../bloc/post/post_state.dart';
import '../core/services/notification_service.dart';
import '../core/theme/app_colors.dart';
import '../repository/post_repository.dart';
import 'create_post_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';
import '../features/events/events_list_screen.dart';
import '../features/maintenance/maintenance_list_screen.dart';
import '../widgets/post_section.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  int _currentIndex = 0;
  final PostRepository _postRepository = PostRepository();
  String currentUsername = 'User';
  String currentProfilePic = '';
  String currentCity = '';

  // Stories ki stream ek hi baar banti hai (har build par nahi)
  late final Stream<QuerySnapshot> _storiesStream;

  @override
  void initState() {
    super.initState();
    _storiesStream = FirebaseFirestore.instance
        .collection('stories')
        .where(
      'createdAt',
      isGreaterThan:
      Timestamp.fromDate(DateTime.now().subtract(const Duration(hours: 24))),
    )
        .orderBy('createdAt', descending: true)
        .snapshots();

    context.read<PostBloc>().add(LoadPostsEvent());
    _fetchCurrentUserData();
  }

  Future<void> _fetchCurrentUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (!mounted) return;
        if (userDoc.exists && userDoc.data() != null) {
          setState(() {
            currentUsername = userDoc.data()?['name'] ?? user.displayName ?? 'Biker';
            currentProfilePic = userDoc.data()?['profilePicUrl'] ?? user.photoURL ?? '';
            currentCity = userDoc.data()?['city'] ?? '';
          });
        } else {
          setState(() {
            currentUsername = user.displayName ?? 'Biker';
            currentProfilePic = user.photoURL ?? '';
          });
        }
      } catch (e) {
        if (!mounted) return;
        setState(() {
          currentUsername = 'Biker';
        });
      }
    }
  }

  String formatTimeAgo(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';

    DateTime postDate = timestamp.toDate();
    DateTime now = DateTime.now();
    Duration difference = now.difference(postDate);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${postDate.day}/${postDate.month}/${postDate.year}';
    }
  }

  void _openCreatePost() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreatePostScreen(
          userId: uid,
          username: currentUsername,
          city: currentCity,
        ),
      ),
    );
  }

  void _showCommentBottomSheet(BuildContext context, String postId, String currentUserId) {
    final TextEditingController commentController = TextEditingController();
    final postBloc = context.read<PostBloc>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.border, width: 1),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 12,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Add a Comment',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: commentController,
                  autofocus: true,
                  maxLines: 3,
                  minLines: 1,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Write your comment...',
                    hintStyle: const TextStyle(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                  ),
                  onPressed: () {
                    if (commentController.text.trim().isNotEmpty) {
                      if (currentUserId.isEmpty) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(content: Text('Please login first to comment!')),
                        );
                        return;
                      }
                      postBloc.add(
                        AddCommentEvent(
                          postId: postId,
                          userId: currentUserId,
                          username: currentUsername,
                          commentText: commentController.text.trim(),
                        ),
                      );

                      FocusScope.of(sheetContext).unfocus();
                      Navigator.pop(sheetContext);
                    }
                  },
                  child: const Text(
                    'Post',
                    style: TextStyle(
                      color: AppColors.textOnPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- STORIES TRAY WIDGET ---
  Widget _buildStoriesSection(String currentUserId) {
    return Container(
      height: 105,
      color: AppColors.background,
      margin: const EdgeInsets.only(bottom: 8),
      child: StreamBuilder<QuerySnapshot>(
        stream: _storiesStream,
        builder: (context, snapshot) {
          final cutoff = DateTime.now().subtract(const Duration(hours: 24));
          Map<String, List<DocumentSnapshot>> userStoriesMap = {};

          if (snapshot.hasData) {
            for (var doc in snapshot.data!.docs) {
              var data = doc.data() as Map<String, dynamic>;

              // 24 ghante se purani story ko screen par na dikhao
              final createdAt = data['createdAt'];
              if (createdAt is Timestamp && createdAt.toDate().isBefore(cutoff)) {
                continue;
              }

              String uId = data['userId'] ?? '';
              if (uId.isNotEmpty) {
                userStoriesMap.putIfAbsent(uId, () => []).add(doc);
              }
            }
          }

          bool hasMyStory =
              currentUserId.isNotEmpty && userStoriesMap.containsKey(currentUserId);
          var activeUserIds =
          userStoriesMap.keys.where((id) => id != currentUserId).toList();

          return ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: activeUserIds.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                var myStories = hasMyStory ? userStoriesMap[currentUserId]! : null;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0),
                  child: GestureDetector(
                    onTap: () {
                      if (hasMyStory && myStories != null) {
                        _showStoryViewer(context, myStories);
                      } else {
                        _openCreatePost();
                      }
                    },
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: hasMyStory ? AppColors.primaryLight : AppColors.primary,
                                  width: 2,
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 28,
                                backgroundColor: AppColors.surface,
                                backgroundImage: currentProfilePic.isNotEmpty
                                    ? NetworkImage(currentProfilePic)
                                    : null,
                                child: currentProfilePic.isEmpty
                                    ? const Icon(Icons.two_wheeler_rounded, color: AppColors.primary, size: 26)
                                    : null,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: hasMyStory ? AppColors.primaryLight : AppColors.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.background, width: 1.5),
                                ),
                                child: Icon(
                                  hasMyStory ? Icons.remove_red_eye : Icons.add,
                                  color: AppColors.textOnPrimary,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Your Story',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              String userId = activeUserIds[index - 1];
              var userDocs = userStoriesMap[userId]!;
              var firstStory = userDocs.first.data() as Map<String, dynamic>;
              String userName = firstStory['userName'] ?? 'User';
              String userPic = firstStory['userProfilePic'] ?? '';

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: GestureDetector(
                  onTap: () => _showStoryViewer(context, userDocs),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.surface,
                          backgroundImage: userPic.isNotEmpty ? NetworkImage(userPic) : null,
                          child: userPic.isEmpty
                              ? const Icon(Icons.person, color: AppColors.primary)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 60,
                        child: Text(
                          userName,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showStoryViewer(BuildContext context, List<DocumentSnapshot> stories) {
    // Query descending hai, isliye reverse karke purani story pehle dikhate hain
    final ordered = stories.reversed.toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => StoryViewerScreen(stories: ordered),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Biker Feed',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Group Rides',
            icon: const Icon(Icons.two_wheeler_rounded, color: AppColors.primary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EventsListScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Bike Maintenance',
            icon: const Icon(Icons.build_circle_outlined, color: AppColors.primary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MaintenanceListScreen()),
              );
            },
          ),
          // --- Yahan Notification Icon Add Kar Diya Hai ---
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_rounded, color: AppColors.primary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _buildStoriesSection(currentUserId),
          Expanded(
            child: BlocBuilder<PostBloc, PostState>(
              builder: (context, state) {
                if (state.status == PostStatus.loading && state.posts.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (state.status == PostStatus.error) {
                  return Center(
                    child: Text(
                      'Error: ${state.errorMessage}',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  );
                }

                if (state.posts.isEmpty) {
                  return const Center(
                    child: Text(
                      'The post has not been uploaded yet!',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    context.read<PostBloc>().add(RefreshPostsEvent());
                    await Future.delayed(const Duration(milliseconds: 800));
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    itemCount: state.posts.length,
                    itemBuilder: (context, index) {
                      final post = state.posts[index];

                      return PostCardWidget(
                        key: ValueKey(post['postId'] ?? index.toString()),
                        post: post,
                        currentUserId: currentUserId,
                        postRepository: _postRepository,
                        formatTimeAgo: formatTimeAgo,
                        onShowCommentBottomSheet: _showCommentBottomSheet,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: AppColors.bottomNavBackground,
        selectedItemColor: AppColors.navSelected,
        unselectedItemColor: AppColors.navUnselected,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EventsListScreen()),
            );
          } else if (index == 2) {
            _openCreatePost();
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MaintenanceListScreen()),
            );
          }
          // else if (index == 4) {
          //   Navigator.push(
          //     context,
          //     MaterialPageRoute(
          //       builder: (context) => const NotificationsScreen(),
          //     ),
          //   );
          // }
          else if (index == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProfileScreen(userId: currentUserId),
              ),
            );
          } else {
            setState(() {
              _currentIndex = index;
            });
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Feed',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.two_wheeler_rounded),
            label: 'Rides',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box_rounded),
            label: 'Create',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.build_rounded),
            label: 'Maintenance',
          ),
          // BottomNavigationBarItem(
          //   icon: Icon(Icons.notifications),
          //   label: 'Notification',
          //  ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// FULL SCREEN STORY VIEWER WITH LIKES & COMMENTS
// ======================================================================
class StoryViewerScreen extends StatefulWidget {
  final List<DocumentSnapshot> stories;
  const StoryViewerScreen({super.key, required this.stories});

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _imageDuration = Duration(seconds: 5);
  static const Duration _maxVideoDuration = Duration(seconds: 30);

  int _index = 0;
  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  late final AnimationController _anim;
  bool _paused = false;
  bool _timerReady = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: _imageDuration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted && !_paused && !_isDeleting) {
          _next();
        }
      });
    _markViewed();
    _loadStory();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  // --- TIMER / PROGRESS ---
  void _loadStory() {
    final data = widget.stories[_index].data() as Map<String, dynamic>? ?? {};
    final String type = data['mediaType'] ?? 'image';

    _anim.stop();
    _anim.value = 0;

    if (type == 'video') {
      // Video ki duration aane par hi timer start hoga
      _timerReady = false;
    } else {
      _startTimer(_imageDuration);
    }
  }

  void _startTimer(Duration d) {
    _timerReady = true;
    _anim.duration = d;
    if (_paused) {
      _anim.value = 0;
    } else {
      _anim.forward(from: 0);
    }
  }

  void _setPaused(bool p) {
    if (!mounted || _paused == p) return;
    setState(() => _paused = p);
    if (p) {
      _anim.stop();
    } else if (_timerReady && !_isDeleting) {
      _anim.forward();
    }
  }

  Future<void> _markViewed() async {
    final doc = widget.stories[_index];
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final ownerId = data['userId'] ?? '';
    final List viewers = data['viewers'] ?? [];

    if (_myUid.isEmpty || _myUid == ownerId || viewers.contains(_myUid)) return;

    try {
      await doc.reference.update({
        'viewers': FieldValue.arrayUnion([_myUid]),
      });
    } catch (_) {}
  }

  Future<Map<String, String>> _fetchUser(
      String uid, {
        String fallbackName = 'User',
        String fallbackPic = '',
      }) async {
    try {
      final d = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final m = d.data();
      if (m != null) {
        return {
          'name': (m['name'] ?? fallbackName).toString(),
          'pic': (m['profilePicUrl'] ?? fallbackPic).toString(),
        };
      }
    } catch (_) {}
    return {'name': fallbackName, 'pic': fallbackPic};
  }

  // Null-safe avatar helper
  Widget _avatar(dynamic pic) {
    final String url = (pic ?? '').toString();
    final bool hasPic = url.startsWith('http');
    return CircleAvatar(
      backgroundImage: hasPic ? NetworkImage(url) : null,
      child: hasPic ? null : const Icon(Icons.person),
    );
  }

  void _next() {
    if (_index < widget.stories.length - 1) {
      setState(() => _index++);
      _markViewed();
      _loadStory();
    } else {
      Navigator.pop(context);
    }
  }

  void _prev() {
    if (_index > 0) {
      setState(() => _index--);
      _markViewed();
      _loadStory();
    } else {
      // Pehli story par ho to wahi dobara shuru karo
      _loadStory();
    }
  }

  // --- LIKE / UNLIKE STORY FUNCTION ---
  Future<void> _toggleLike(String storyId) async {
    if (_myUid.isEmpty) return;
    try {
      final storyData = widget.stories[_index].data() as Map<String, dynamic>? ?? {};
      final storyOwnerId = storyData['userId'] ?? '';

      final likeRef = FirebaseFirestore.instance
          .collection('stories')
          .doc(storyId)
          .collection('likes')
          .doc(_myUid);

      final docSnap = await likeRef.get();
      if (docSnap.exists) {
        await likeRef.delete();
      } else {
        final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(_myUid).get();
        final userData = userDoc.data();
        final senderName = userData?['name'] ?? 'Biker';

        await likeRef.set({
          'userId': _myUid,
          'userName': senderName,
          'userPic': userData?['profilePicUrl'] ?? '',
          'likedAt': FieldValue.serverTimestamp(),
        });

        // Agar apni story nahi hai toh Story Like ka notification bhejein
        if (storyOwnerId.isNotEmpty && storyOwnerId != _myUid) {
          await NotificationService().sendLikeNotification(
            receiverId: storyOwnerId,
            senderName: senderName,
            isStory: true,
          );
        }
      }
    } catch (e) {
      debugPrint('Error toggling story like: $e');
    }
  }

  // --- DELETE STORY (likes aur comments ke saath) ---
  Future<void> _deleteStory(String storyId) async {
    final db = FirebaseFirestore.instance;
    final storyRef = db.collection('stories').doc(storyId);

    for (final sub in ['likes', 'comments']) {
      try {
        final snap = await storyRef.collection(sub).get();
        if (snap.docs.isEmpty) continue;
        final batch = db.batch();
        for (final d in snap.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      } catch (_) {
        // Rules ki wajah se fail ho to bhi story delete honi chahiye
      }
    }

    await storyRef.delete();
  }

  // --- SEND COMMENT / REPLY ON STORY ---
  void _sendStoryComment(String storyId) {
    if (_myUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first to reply!')),
      );
      return;
    }

    // Story owner ki ID (notification bhejne ke liye)
    final storyOwnerId =
        (widget.stories[_index].data() as Map<String, dynamic>? ?? {})['userId'] ?? '';

    final TextEditingController commentController = TextEditingController();
    _setPaused(true);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.border, width: 1),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Reply to Story',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentController,
                autofocus: true,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: const TextStyle(color: AppColors.textSecondary),
                  filled: true,
                  fillColor: AppColors.inputBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final text = commentController.text.trim();
                  if (text.isEmpty) return;

                  try {
                    final userDoc = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(_myUid)
                        .get();
                    final userData = userDoc.data();
                    final senderName = userData?['name'] ?? 'Biker';

                    await FirebaseFirestore.instance
                        .collection('stories')
                        .doc(storyId)
                        .collection('comments')
                        .add({
                      'senderId': _myUid,
                      'senderName': senderName,
                      'senderPic': userData?['profilePicUrl'] ?? '',
                      'commentText': text,
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    // Story owner ko notification bhejein (agar apni story nahi hai)
                    if (storyOwnerId.isNotEmpty && storyOwnerId != _myUid) {
                      await NotificationService().sendCommunityNotification(
                        receiverId: storyOwnerId,
                        title: 'New Story Reply 💬',
                        body: '$senderName replied to your story: "$text"',
                        type: 'comment',
                      );
                    }

                    if (!sheetContext.mounted) return;
                    FocusScope.of(sheetContext).unfocus();
                    Navigator.pop(sheetContext);

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Reply sent successfully!')),
                    );
                  } catch (e) {
                    debugPrint('Error sending story reply: $e');
                    if (!sheetContext.mounted) return;
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(content: Text('Failed to send reply. Try again.')),
                    );
                  }
                },
                child: const Text('Send', style: TextStyle(color: AppColors.textOnPrimary, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      if (mounted && !_isDeleting) _setPaused(false);
    });
  }

  // --- VIEWS, LIKES & COMMENTS ANALYTICS SHEET (FOR OWNER) ---
  void _showStoryAnalytics(DocumentSnapshot storyDoc, List viewers) {
    final storyId = storyDoc.id;
    _setPaused(true);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.border, width: 1),
      ),
      builder: (sheetContext) {
        return DefaultTabController(
          length: 3,
          child: Container(
            height: MediaQuery.of(sheetContext).size.height * 0.6,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                const TabBar(
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  tabs: [
                    Tab(text: 'Views'),
                    Tab(text: 'Likes'),
                    Tab(text: 'Comments'),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: TabBarView(
                    children: [
                      // 1. Views List
                      viewers.isEmpty
                          ? const Center(child: Text('No views yet'))
                          : ListView.builder(
                        itemCount: viewers.length,
                        itemBuilder: (context, i) {
                          return FutureBuilder<Map<String, String>>(
                            future: _fetchUser(viewers[i].toString()),
                            builder: (context, snap) {
                              return ListTile(
                                leading: _avatar(snap.data?['pic']),
                                title: Text(snap.data?['name'] ?? 'User'),
                              );
                            },
                          );
                        },
                      ),

                      // 2. Likes List Stream
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('stories')
                            .doc(storyId)
                            .collection('likes')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return const Center(child: Text('No likes yet'));
                          }
                          final docs = snapshot.data!.docs;
                          return ListView.builder(
                            itemCount: docs.length,
                            itemBuilder: (context, i) {
                              final data = docs[i].data() as Map<String, dynamic>;
                              return ListTile(
                                leading: _avatar(data['userPic']),
                                title: Text(data['userName'] ?? 'User'),
                                trailing: const Icon(Icons.favorite,
                                    color: Colors.red, size: 20),
                              );
                            },
                          );
                        },
                      ),

                      // 3. Comments List Stream
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('stories')
                            .doc(storyId)
                            .collection('comments')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return const Center(child: Text('No comments yet'));
                          }
                          final docs = snapshot.data!.docs;
                          return ListView.builder(
                            itemCount: docs.length,
                            itemBuilder: (context, i) {
                              final data = docs[i].data() as Map<String, dynamic>;
                              return ListTile(
                                leading: _avatar(data['senderPic']),
                                title: Text(data['senderName'] ?? 'User'),
                                subtitle: Text(data['commentText'] ?? ''),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      if (mounted && !_isDeleting) _setPaused(false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final storyDoc = widget.stories[_index];

    return Scaffold(
      backgroundColor: Colors.black,
      body: StreamBuilder<DocumentSnapshot>(
        stream: storyDoc.reference.snapshots(),
        builder: (context, snapshot) {
          final data =
              (snapshot.data?.data() ?? storyDoc.data()) as Map<String, dynamic>? ?? {};

          final String storyId = storyDoc.id;
          final String mediaUrl = data['mediaUrl'] ?? '';
          final String mediaType = data['mediaType'] ?? 'image';
          final String storyUserId = data['userId'] ?? '';
          final String storyName = data['userName'] ?? 'User';
          final String storyPic = data['userProfilePic'] ?? '';
          final List viewers = data['viewers'] ?? [];
          final bool isMyStory = _myUid == storyUserId;

          return Stack(
            children: [
              // 1) Media View
              Positioned.fill(
                child: mediaType == 'video'
                    ? StoryVideoPlayer(
                  key: ValueKey(storyId),
                  videoUrl: mediaUrl,
                  paused: _paused,
                  onReady: (d) {
                    if (!mounted) return;
                    _startTimer(d > _maxVideoDuration ? _maxVideoDuration : d);
                  },
                )
                    : Image.network(
                  mediaUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (c, child, p) => p == null
                      ? child
                      : const Center(
                    child: CircularProgressIndicator(color: Colors.green),
                  ),
                  errorBuilder: (c, e, s) => const Center(
                    child: Icon(Icons.broken_image, color: Colors.white54, size: 64),
                  ),
                ),
              ),

              // 2) Left / Right tap zones (tap = next/prev, long press = pause)
              Positioned.fill(
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _prev,
                        onLongPressStart: (_) => _setPaused(true),
                        onLongPressEnd: (_) => _setPaused(false),
                        onLongPressCancel: () => _setPaused(false),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _next,
                        onLongPressStart: (_) => _setPaused(true),
                        onLongPressEnd: (_) => _setPaused(false),
                        onLongPressCancel: () => _setPaused(false),
                      ),
                    ),
                  ],
                ),
              ),

              // 3) Header & Progress Bars
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black87, Colors.transparent],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 24),
                      child: Column(
                        children: [
                          // Animated progress bars
                          AnimatedBuilder(
                            animation: _anim,
                            builder: (context, _) {
                              return Row(
                                children: List.generate(widget.stories.length, (i) {
                                  final double v = i < _index
                                      ? 1.0
                                      : (i == _index ? _anim.value : 0.0);
                                  return Expanded(
                                    child: Container(
                                      height: 3,
                                      margin: const EdgeInsets.symmetric(horizontal: 2),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(2),
                                        child: LinearProgressIndicator(
                                          value: v,
                                          minHeight: 3,
                                          backgroundColor: Colors.white30,
                                          valueColor: const AlwaysStoppedAnimation<Color>(
                                              AppColors.primary),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.grey[700],
                                backgroundImage: storyPic.startsWith('http')
                                    ? NetworkImage(storyPic)
                                    : null,
                                child: storyPic.startsWith('http')
                                    ? null
                                    : const Icon(Icons.person, color: Colors.white),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  storyName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              if (isMyStory)
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                                  onPressed: () {
                                    _setPaused(true);
                                    showDialog(
                                      context: context,
                                      builder: (BuildContext dialogContext) {
                                        return AlertDialog(
                                          title: const Text('Delete Story'),
                                          content: const Text(
                                              'Are you sure you want to delete this story?'),
                                          actions: [
                                            TextButton(
                                              child: const Text('Cancel'),
                                              onPressed: () =>
                                                  Navigator.of(dialogContext).pop(),
                                            ),
                                            TextButton(
                                              child: const Text('Delete',
                                                  style: TextStyle(color: Colors.red)),
                                              onPressed: () async {
                                                _isDeleting = true;
                                                _anim.stop();
                                                Navigator.of(dialogContext).pop();
                                                await _deleteStory(storyId);
                                                if (!mounted) return;
                                                Navigator.pop(this.context);
                                              },
                                            ),
                                          ],
                                        );
                                      },
                                    ).then((_) {
                                      if (mounted && !_isDeleting) _setPaused(false);
                                    });
                                  },
                                ),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 4) Footer Controls: Creator ke liye Activity, Viewers ke liye Reply + Like button
              Positioned(
                bottom: 20,
                left: 16,
                right: 16,
                child: SafeArea(
                  top: false,
                  child: isMyStory
                      ? Center(
                    child: GestureDetector(
                      onTap: () => _showStoryAnalytics(storyDoc, viewers),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.remove_red_eye,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Activity (${viewers.length} views)',
                              style: const TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                      : Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _sendStoryComment(storyId),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Text(
                              'Reply to story...',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (_myUid.isNotEmpty)
                        StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('stories')
                              .doc(storyId)
                              .collection('likes')
                              .doc(_myUid)
                              .snapshots(),
                          builder: (context, snapshot) {
                            final bool isLiked =
                                snapshot.hasData && snapshot.data!.exists;
                            return CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: Icon(
                                  isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: isLiked ? Colors.red : Colors.white,
                                ),
                                onPressed: () => _toggleLike(storyId),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ======================================================================
// STORY VIDEO PLAYER WIDGET
// ======================================================================
class StoryVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final bool paused;
  // Video tayyar hone par (ya error par) parent ko duration batata hai
  final ValueChanged<Duration>? onReady;

  const StoryVideoPlayer({
    super.key,
    required this.videoUrl,
    this.paused = false,
    this.onReady,
  });

  @override
  State<StoryVideoPlayer> createState() => _StoryVideoPlayerState();
}

class _StoryVideoPlayerState extends State<StoryVideoPlayer> {
  late VideoPlayerController _controller;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      if (!widget.paused) _controller.play();
      widget.onReady?.call(_controller.value.duration);
    }).catchError((_) {
      if (!mounted) return;
      setState(() => _hasError = true);
      // Error par bhi story atakni nahi chahiye
      widget.onReady?.call(const Duration(seconds: 5));
    });
  }

  @override
  void didUpdateWidget(covariant StoryVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused != widget.paused && _controller.value.isInitialized) {
      if (widget.paused) {
        _controller.pause();
      } else {
        _controller.play();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return const Center(
        child: Icon(Icons.error_outline, color: Colors.white54, size: 64),
      );
    }

    if (!_controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.green));
    }

    return Center(
      child: AspectRatio(
        aspectRatio: _controller.value.aspectRatio,
        child: VideoPlayer(_controller),
      ),
    );
  }
}