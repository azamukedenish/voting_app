import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_app/data/vote_repository.dart';
import 'package:voting_app/main.dart';
import 'package:voting_app/models/vote.dart';

class MemoryVoteRepository implements VoteRepository {
  final List<Vote> votes = [];
  int _nextId = 1;

  @override
  Future<Vote> createVote(Vote vote) async {
    final savedVote = vote.copyWith(id: _nextId++);
    votes.insert(0, savedVote);
    return savedVote;
  }

  @override
  Future<void> deleteVote(int id) async {
    votes.removeWhere((vote) => vote.id == id);
  }

  @override
  Future<List<Vote>> getVotes() async => List.unmodifiable(votes);

  @override
  Future<void> updateVote(Vote vote) async {
    final index = votes.indexWhere((item) => item.id == vote.id);
    votes[index] = vote;
  }
}

void main() {
  testWidgets('creates, reads, updates, and deletes a voter record', (
    tester,
  ) async {
    final repository = MemoryVoteRepository();
    await tester.pumpWidget(VotingApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('World Cup Vote'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Brazil').first, 150);
    await tester.tap(find.text('Brazil').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Ama');
    await tester.tap(find.text('Save vote'));
    await tester.pumpAndSettle();

    expect(find.text('Voter records'), findsOneWidget);
    expect(find.text('Ama'), findsOneWidget);
    expect(find.text('Team: Brazil'), findsOneWidget);
    expect(find.text('Database ID: 1'), findsOneWidget);
    expect(repository.votes, hasLength(1));

    await tester.tap(find.byKey(const ValueKey('edit-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Amina');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Amina'), findsOneWidget);
    expect(repository.votes.single.voterName, 'Amina');

    await tester.tap(find.byKey(const ValueKey('delete-1')));
    await tester.pumpAndSettle();
    expect(find.text('Delete vote?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(
      find.text('No voter records yet. Tap Create or Add voter.'),
      findsOne,
    );
    expect(repository.votes, isEmpty);
  });
}
