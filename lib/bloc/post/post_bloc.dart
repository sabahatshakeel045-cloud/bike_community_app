import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repository/post_repository.dart';
import 'post_event.dart';
import 'post_state.dart';

class PostBloc extends Bloc<PostEvent, PostState> {
  final PostRepository _postRepository;

  PostBloc(this._postRepository) : super(const PostState()) {
    on<SubmitPostEvent>(_onSubmitPost);
    on<LoadPostsEvent>(_onLoadPosts);
    on<RefreshPostsEvent>(_onRefreshPosts);
    on<LoadUserPostsEvent>(_onLoadUserPosts);
    on<DeletePostEvent>(_onDeletePost);
    on<ToggleLikeEvent>(_onToggleLike);
    on<AddCommentEvent>(_onAddComment);
  }

  Future<void> _onSubmitPost(
      SubmitPostEvent event,
      Emitter<PostState> emit,
      ) async {
    emit(state.copyWith(status: PostStatus.loading));
    try {
      String? imageUrl;
      String? videoUrl;

      // Agar user ne image select ki hai toh image upload karein
      if (event.imageFile != null) {
        imageUrl = await _postRepository.uploadImage(event.imageFile!);
      }

      // Agar user ne video select ki hai toh video upload karein
      if (event.videoFile != null) {
        videoUrl = await _postRepository.uploadVideo(event.videoFile!);
      }

      // Firestore mein post create karein
      await _postRepository.createPost(
        userId: event.userId,
        username: event.username,
        city: event.city,
        caption: event.caption,
        imageUrl: imageUrl ?? '', // Agar image nahi hai toh empty string
        videoUrl: videoUrl, // Video URL (optional)
        profileImageUrl: event.profileImageUrl,
      );

      emit(state.copyWith(status: PostStatus.success));
    } catch (e) {
      emit(state.copyWith(
        status: PostStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }
  Future<void> _onRefreshPosts(
      RefreshPostsEvent event,
      Emitter<PostState> emit,
      ) async {
    try {
      final fetchedPosts = await _postRepository.getPostsStream().first;
      final shuffledPosts = fetchedPosts.toList()..shuffle();
      emit(state.copyWith(
        status: PostStatus.loaded,
        posts: shuffledPosts,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: PostStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onLoadPosts(
      LoadPostsEvent event,
      Emitter<PostState> emit,
      ) async {
    emit(state.copyWith(status: PostStatus.loading));
    try {
      await emit.forEach<List<Map<String, dynamic>>>(
        _postRepository.getPostsStream(),
        onData: (fetchedPosts) {

          return state.copyWith(
            status: PostStatus.loaded,
            posts: fetchedPosts,
          );
        },
        onError: (error, stackTrace) {
          return state.copyWith(
            status: PostStatus.error,
            errorMessage: error.toString(),
          );
        },
      );
    } catch (e) {
      emit(state.copyWith(
        status: PostStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onLoadUserPosts(
      LoadUserPostsEvent event,
      Emitter<PostState> emit,
      ) async {
    emit(state.copyWith(status: PostStatus.loading));
    try {
      await emit.forEach<List<Map<String, dynamic>>>(
        _postRepository.getUserPostsStream(event.userId),
        onData: (userFetchedPosts) {
          return state.copyWith(
            status: PostStatus.loaded,
            userPosts: userFetchedPosts,
          );
        },
        onError: (error, stackTrace) {
          return state.copyWith(
            status: PostStatus.error,
            errorMessage: error.toString(),
          );
        },
      );
    } catch (e) {
      emit(state.copyWith(
        status: PostStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onDeletePost(
      DeletePostEvent event,
      Emitter<PostState> emit,
      ) async {
    try {
      await _postRepository.deletePost(event.postId);
    } catch (e) {
      print("Delete Error: $e");
    }
  }

  Future<void> _onToggleLike(
      ToggleLikeEvent event,
      Emitter<PostState> emit,
      ) async {
    try {
      await _postRepository.toggleLike(event.postId, event.userId);
    } catch (e) {
      print("Like Error: $e");
    }
  }

  Future<void> _onAddComment(
      AddCommentEvent event,
      Emitter<PostState> emit,
      ) async {
    try {
      await _postRepository.addComment(
        postId: event.postId,
        userId: event.userId,
        username: event.username,
        commentText: event.commentText,
      );
    } catch (e) {
      print("Comment Error: $e");
    }
  }
}