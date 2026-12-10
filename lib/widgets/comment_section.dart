import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../repository/post_repository.dart';

/// Comment button par ye function call karein:
/// showCommentsBottomSheet(
///   context: context,
///   postId: postId,
///   postRepository: postRepository,
/// );
Future<void> showCommentsBottomSheet({
  required BuildContext context,
  required String postId,
  required PostRepository postRepository,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CommentsBottomSheet(
      postId: postId,
      postRepository: postRepository,
    ),
  );
}

// ---------------------------------------------------------------------------
// Purana inline widget (agar post_section mein abhi use ho raha hai to chalta rahega)
// ---------------------------------------------------------------------------
class CommentSectionWidget extends StatelessWidget {
  final String postId;
  final PostRepository postRepository;

  const CommentSectionWidget({
    super.key,
    required this.postId,
    required this.postRepository,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: postRepository.getCommentsStream(postId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Text(
              'No comments yet.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          );
        }

        // Sirf top-level comments (replies sheet mein dikhengi)
        final comments = snapshot.data!
            .where((c) => ((c['parentId'] ?? '') as String).isEmpty)
            .toList();

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
          padding: const EdgeInsets.all(10.0),
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: comments.map((comment) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${comment['username'] ?? 'User'}: ',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.primary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        comment['commentText'] ?? '',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Instagram-style Comments Bottom Sheet
// ---------------------------------------------------------------------------
class _ReplyTarget {
  final String parentId; // top-level comment ki ID
  final String userId;
  final String username;

  const _ReplyTarget({
    required this.parentId,
    required this.userId,
    required this.username,
  });
}

class CommentsBottomSheet extends StatefulWidget {
  final String postId;
  final PostRepository postRepository;

  const CommentsBottomSheet({
    super.key,
    required this.postId,
    required this.postRepository,
  });

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final Set<String> _expanded = {};

  _ReplyTarget? _replyTarget;
  String _currentUserId = '';
  String _currentUsername = 'User';
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _currentUserId = user.uid;

    String? name;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      // Alag-alag possible field names check karte hain
      for (final key in ['username', 'name', 'userName', 'fullName']) {
        final value = data?[key];
        if (value is String && value.trim().isNotEmpty) {
          name = value.trim();
          break;
        }
      }
    } catch (_) {}

    // Firestore se na mile to Auth ka naam / email ka pehla hissa
    if (name == null || name.isEmpty) {
      final display = user.displayName;
      if (display != null && display.trim().isNotEmpty) {
        name = display.trim();
      } else {
        name = user.email?.split('@').first;
      }
    }

    if (name != null && name.isNotEmpty) _currentUsername = name;
  }

  void _startReply(Map<String, dynamic> comment) {
    final commentId = (comment['commentId'] ?? '') as String;
    final existingParent = (comment['parentId'] ?? '') as String;
    // Reply par reply karo to bhi usi top-level comment ke neeche aayega
    final parentId = existingParent.isNotEmpty ? existingParent : commentId;

    setState(() {
      _replyTarget = _ReplyTarget(
        parentId: parentId,
        userId: (comment['userId'] ?? '') as String,
        username: (comment['username'] ?? 'User') as String,
      );
      _expanded.add(parentId);
    });
    _focusNode.requestFocus();
  }

  void _cancelReply() {
    setState(() => _replyTarget = null);
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending || _currentUserId.isEmpty) return;

    setState(() => _isSending = true);
    try {
      await widget.postRepository.addComment(
        postId: widget.postId,
        userId: _currentUserId,
        username: _currentUsername,
        commentText: text,
        parentCommentId: _replyTarget?.parentId,
        replyToUserId: _replyTarget?.userId,
        replyToUsername: _replyTarget?.username,
      );
      _controller.clear();
      if (mounted) setState(() => _replyTarget = null);
    } catch (e) {
      debugPrint('Error adding comment: $e');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  String _timeAgo(dynamic ts) {
    if (ts is! Timestamp) return 'now';
    final diff = DateTime.now().difference(ts.toDate());
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surfaceDark,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Comments',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Expanded(child: _buildCommentsList(scrollController)),
                _buildInputArea(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommentsList(ScrollController scrollController) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: widget.postRepository.getCommentsStream(widget.postId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return ListView(
            controller: scrollController,
            children: const [
              Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }

        final all = snapshot.data!;
        final topLevel = <Map<String, dynamic>>[];
        final repliesMap = <String, List<Map<String, dynamic>>>{};

        for (final c in all) {
          final parentId = (c['parentId'] ?? '') as String;
          if (parentId.isEmpty) {
            topLevel.add(c);
          } else {
            repliesMap.putIfAbsent(parentId, () => []).add(c);
          }
        }

        if (topLevel.isEmpty) {
          return ListView(
            controller: scrollController,
            children: const [
              Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'No comments yet.\nBe the first to comment!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
            ],
          );
        }

        return ListView.builder(
          controller: scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: topLevel.length,
          itemBuilder: (context, index) {
            final comment = topLevel[index];
            final commentId = (comment['commentId'] ?? '') as String;
            final replies = repliesMap[commentId] ?? [];
            final isExpanded = _expanded.contains(commentId);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _commentTile(comment, isReply: false),
                if (replies.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 44, bottom: 4),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isExpanded) {
                            _expanded.remove(commentId);
                          } else {
                            _expanded.add(commentId);
                          }
                        });
                      },
                      child: Text(
                        isExpanded
                            ? 'Hide replies'
                            : 'View ${replies.length} ${replies.length == 1 ? 'reply' : 'replies'}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (isExpanded)
                  ...replies.map((r) => _commentTile(r, isReply: true)),
              ],
            );
          },
        );
      },
    );
  }

  Widget _commentTile(Map<String, dynamic> c, {required bool isReply}) {
    final username = (c['username'] ?? 'User').toString();
    final text = (c['commentText'] ?? '').toString();
    final replyTo = (c['replyToUsername'] ?? '').toString();
    final initial = username.isNotEmpty ? username[0].toUpperCase() : 'U';

    return Padding(
      padding: EdgeInsets.only(left: isReply ? 44 : 0, top: 6, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: isReply ? 12 : 16,
            backgroundColor: AppColors.primary.withAlpha(50),
            child: Text(
              initial,
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: isReply ? 11 : 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      username,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _timeAgo(c['createdAt']),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                    children: [
                      if (isReply && replyTo.isNotEmpty)
                        TextSpan(
                          text: '@$replyTo ',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      TextSpan(text: text),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _startReply(c),
                  child: const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Reply',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyTarget != null)
            Container(
              width: double.infinity,
              color: AppColors.border.withAlpha(60),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Replying to @${_replyTarget!.username}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _cancelReply,
                    child: const Icon(
                      Icons.close,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: _replyTarget != null
                          ? 'Write a reply...'
                          : 'Add a comment...',
                      hintStyle:
                      const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: Colors.black26,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.primary),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                _isSending
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
                    : IconButton(
                  onPressed: _send,
                  icon: const Icon(Icons.send, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}