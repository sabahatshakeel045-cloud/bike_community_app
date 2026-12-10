import 'package:equatable/equatable.dart';

enum PostStatus { initial, loading, success, error, loaded }

class PostState extends Equatable {
  final PostStatus status;
  final String errorMessage;
  final List<Map<String, dynamic>> posts;
  final List<Map<String, dynamic>> userPosts;

  const PostState({
    this.status = PostStatus.initial,
    this.errorMessage = '',
    this.posts = const [],
    this.userPosts = const [],
  });

  PostState copyWith({
    PostStatus? status,
    String? errorMessage,
    List<Map<String, dynamic>>? posts,
    List<Map<String, dynamic>>? userPosts,
  }) {
    return PostState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      posts: posts ?? this.posts,
      userPosts: userPosts ?? this.userPosts,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, posts, userPosts];
}