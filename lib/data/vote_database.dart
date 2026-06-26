// Provides utilities for working with file paths.
import 'package:path/path.dart';

// Provides SQLite database support for Flutter.
import 'package:sqflite/sqflite.dart';

// Imports the Vote model.
import '../models/vote.dart';

// Imports the repository interface that this class implements.
import 'vote_repository.dart';

// Handles all database operations related to votes.
class VoteDatabase implements VoteRepository {
  // Private constructor to prevent creating multiple instances.
  VoteDatabase._();

  // Single shared instance of the database class.
  static final VoteDatabase instance = VoteDatabase._();

  // Database name, version, and table name constants.
  static const _databaseName = 'world_cup_votes.db';
  static const _databaseVersion = 1;
  static const _tableName = 'votes';

  // Holds the database connection once it is opened.
  Database? _database;

  // Opens the database if it is not already open.
  // If already open, it returns the existing database connection.
  Future<Database> get database async {
    if (_database != null) return _database!;

    // Gets the default database storage location on the device.
    final databasePath = await getDatabasesPath();

    // Opens the database and creates it if it does not exist.
    _database = await openDatabase(
      join(databasePath, _databaseName),
      version: _databaseVersion,

      // Creates the votes table when the database is first created.
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            voter_name TEXT NOT NULL,
            team TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  // Inserts a new vote into the database.
  @override
  Future<Vote> createVote(Vote vote) async {
    final db = await database;

    // Converts the Vote object to a Map.
    // The id is removed because it is generated automatically by SQLite.
    final values = vote.toMap()..remove('id');

    // Inserts the vote and returns the generated id.
    final id = await db.insert(_tableName, values);

    // Returns a new Vote object that includes the generated id.
    return vote.copyWith(id: id);
  }

  // Retrieves all votes from the database.
  @override
  Future<List<Vote>> getVotes() async {
    final db = await database;

    // Reads all rows from the votes table,
    // with the newest votes shown first.
    final rows = await db.query(_tableName, orderBy: 'created_at DESC');

    // Converts each database row into a Vote object.
    return rows.map(Vote.fromMap).toList();
  }

  // Updates an existing vote in the database.
  @override
  Future<void> updateVote(Vote vote) async {
    // A vote must already have an id before it can be updated.
    if (vote.id == null) {
      throw ArgumentError('A vote must have an id before it can be updated.');
    }

    final db = await database;

    // Converts the Vote object to a Map.
    // The id is removed because it should not be updated.
    final values = vote.toMap()..remove('id');

    // Updates the vote row that matches the given id.
    await db.update(
      _tableName,
      values,
      where: 'id = ?',
      whereArgs: [vote.id],
    );
  }

  // Deletes a vote from the database using its id.
  @override
  Future<void> deleteVote(int id) async {
    final db = await database;

    // Deletes the row where the id matches the given value.
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}