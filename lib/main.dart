import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'package:firebase_core/firebase_core.dart';



Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyDsorpYA1PX0yT2TA-pFP1f2bLfkWpFifg",
  authDomain: "leave-management-system-88d26.firebaseapp.com",
  projectId: "leave-management-system-88d26",
  storageBucket: "leave-management-system-88d26.firebasestorage.app",
  messagingSenderId: "378357513231",
  appId: "1:378357513231:web:b16a012a6f4fafafd1377a",
  measurementId: "G-W5DZGXPV8Q"
      ),
    );
  } else {
    await Firebase.initializeApp();
  }
  

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Leavify',
      theme: ThemeData(
        primarySwatch: Colors.green,
        fontFamily: 'Inter',
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const WelcomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
