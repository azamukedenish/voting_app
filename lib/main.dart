// Imports Flutter's Material Design widgets.
import 'package:flutter/material.dart';

// Imports sqflite for SQLite database support.
import 'package:sqflite/sqflite.dart';

// Imports the concrete database implementation for storing votes.
import 'data/vote_database.dart';

// Imports the repository interface used by the app.
import 'data/vote_repository.dart';

// Imports the main voting screen.
import 'screens/voting_home_page.dart';

// Entry point of the Flutter application.
void main() {
  // Ensures Flutter is fully initialized before using plugins or platform services.
  WidgetsFlutterBinding.ensureInitialized();

  // Registers sqflite's mobile database factory explicitly.
  // Flutter normally does this through its generated plugin registrant,
  // but doing it here also makes database startup more reliable
  // after Android hot restarts.
  databaseFactoryOrNull ??= databaseFactorySqflitePlugin;

  // Starts the application.
  runApp(const VotingApp());
}

// Root widget of the voting application.
class VotingApp extends StatelessWidget {
  // Creates the app widget.
  // A custom repository can be passed for testing or alternative data storage.
  const VotingApp({super.key, this.repository});

  // Repository used to manage vote data.
  // If null, the app uses the default SQLite database implementation.
  final VoteRepository? repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Application title.
      title: 'World Cup Vote',

      // Removes the debug banner shown in debug mode.
      debugShowCheckedModeBanner: false,

      // Defines the visual style of the application.
      theme: ThemeData(
        // Creates a color scheme from the given seed color.
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF126B3A),
          brightness: Brightness.light,
        ),

        // Enables Material 3 design.
        useMaterial3: true,

        // Sets the default background color for scaffold screens.
        scaffoldBackgroundColor: const Color(0xFFF4F7F5),

        // Sets the default card style.
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
        ),
      ),

      // Opens the home page and provides the vote repository.
      // If no repository is supplied, the SQLite database instance is used.
      home: VotingHomePage(
        repository: repository ?? VoteDatabase.instance,
      ),
    );
  }
}