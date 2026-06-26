// Imports the Vote model used by the repository methods.
import '../models/vote.dart';

// Defines the contract for vote-related data operations.
// Any class that implements this repository must provide
// methods for creating, reading, updating, and deleting votes.
abstract class VoteRepository {
  // Retrieves all votes.
  Future<List<Vote>> getVotes();

  // Creates and saves a new vote.
  // Returns the saved Vote, usually with a generated id.
  Future<Vote> createVote(Vote vote);

  // Updates an existing vote.
  Future<void> updateVote(Vote vote);

  // Deletes a vote using its unique id.
  Future<void> deleteVote(int id);
}