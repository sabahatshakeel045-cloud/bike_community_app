import 'package:bike_community_app/core/theme/app_theme.dart';
import 'package:bike_community_app/repository/profile_repository.dart';
import 'package:bike_community_app/bloc/login/login_bloc.dart';
import 'package:bike_community_app/bloc/profile/profile_bloc.dart';
import 'package:bike_community_app/bloc/profile/profile_event.dart';
import 'package:bike_community_app/bloc/post/post_bloc.dart';
import 'package:bike_community_app/repository/auth_repository.dart';
import 'package:bike_community_app/repository/post_repository.dart';
import 'package:bike_community_app/view/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'firebase_options.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await NotificationService().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LoginBloc>(
          create: (context) => LoginBloc(authRepository: AuthRepository()),
        ),
        BlocProvider<ProfileBloc>(
          create: (context) => ProfileBloc(
            profileRepository: ProfileRepository(),
          )..add(const LoadProfile()),
        ),
        BlocProvider<PostBloc>(
          create: (context) => PostBloc(PostRepository()),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Bike Community App',
        theme: AppTheme.darkTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: const SplashScreen(),
      ),
    );
  }
}