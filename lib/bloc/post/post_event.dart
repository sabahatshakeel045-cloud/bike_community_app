import 'dart:io';
import 'package:equatable/equatable.dart';

abstract class PostEvent extends Equatable {
  const PostEvent();

  @override
  List<Object?> get props => [];
}

class SubmitPostEvent extends PostEvent {
  final File? imageFile; // <--- Ab yeh optional ho gaya hai
  final File? videoFile; // <--- Yeh naya video file add kiya hai
  final String caption;
  final String username;
  final String city;
  final String userId;
  final String profileImageUrl;
  final String? videoUrl;  // <--- Cloudinary se aane wala video URL

  const SubmitPostEvent({
    this.imageFile,
    this.videoFile,
    required this.caption,
    required this.username,
    required this.city,
    required this.userId,
    required this.profileImageUrl,
    this.videoUrl,
  });

  @override
  List<Object?> get props => [
    imageFile,
    videoFile,
    caption,
    username,
    city,
    userId,
    profileImageUrl,
    videoUrl,
  ];
}

class LoadPostsEvent extends PostEvent {}

// <-- Naya RefreshPostsEvent yahan add kar diya hai taaki pull-to-refresh par reels shuffle ho sakein -->
class RefreshPostsEvent extends PostEvent {}

class LoadUserPostsEvent extends PostEvent {
  final String userId;

  const LoadUserPostsEvent({required this.userId});

  @override
  List<Object?> get props => [userId];
}

class DeletePostEvent extends PostEvent {
  final String postId;

  const DeletePostEvent({required this.postId});

  @override
  List<Object?> get props => [postId];
}

class ToggleLikeEvent extends PostEvent {
  final String postId;
  final String userId;

  const ToggleLikeEvent({required this.postId, required this.userId});

  @override
  List<Object?> get props => [postId, userId];
}

class AddCommentEvent extends PostEvent {
  final String postId;
  final String userId;
  final String username;
  final String commentText;

  const AddCommentEvent({
    required this.postId,
    required this.userId,
    required this.username,
    required this.commentText,
  });

  @override
  List<Object?> get props => [postId, userId, username, commentText];
}