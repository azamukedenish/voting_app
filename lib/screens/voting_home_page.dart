// Imports Flutter Material Design widgets.
import 'package:flutter/material.dart';

// Imports the vote repository interface.
import '../data/vote_repository.dart';

// Imports the Vote model.
import '../models/vote.dart';

// Stores the available teams and their flag emojis.
// The key is the team name, and the value is the flag shown in the UI.
const teams = <String, String>{
  'Brazil': '🇧🇷',
  'Spain': '🇪🇸',
  'Germany': '🇩🇪',
  'Ghana': '🇬🇭',
  'South Africa': '🇿🇦',
};

// Main home page for the voting application.
class VotingHomePage extends StatefulWidget {
  // Creates the voting home page and requires a vote repository.
  const VotingHomePage({super.key, required this.repository});

  // Repository used to perform vote operations such as create, read, update,
  // and delete.
  final VoteRepository repository;

  @override
  State<VotingHomePage> createState() => _VotingHomePageState();
}

// State class that manages the voting page data and user interactions.
class _VotingHomePageState extends State<VotingHomePage> {
  // Stores the list of votes loaded from the repository.
  List<Vote> _votes = [];

  // Tracks whether votes are currently being loaded.
  bool _isLoading = true;

  // Stores an error message if loading votes fails.
  String? _errorMessage;

  // Tracks the currently selected page in the bottom navigation bar.
  // 0 = Teams page, 1 = Voters page.
  int _selectedPage = 0;

  @override
  void initState() {
    super.initState();

    // Load votes immediately when the page is opened.
    _loadVotes();
  }

  // Loads all votes from the repository.
  Future<void> _loadVotes() async {
    try {
      final votes = await widget.repository.getVotes();

      // Prevent updating the UI if the widget has already been removed.
      if (!mounted) return;

      setState(() {
        _votes = votes;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not load votes: $error';
      });
    }
  }

  // Opens the vote form dialog.
  // If a vote is provided, the form is used for editing.
  // If no vote is provided, the form is used for creating a new vote.
  Future<void> _openVoteForm({Vote? vote, String? initialTeam}) async {
    final result = await showDialog<_VoteFormResult>(
      context: context,
      builder:
          (context) => _VoteFormDialog(vote: vote, initialTeam: initialTeam),
    );

    // If the user cancels the dialog, no action is taken.
    if (result == null) return;

    try {
      if (vote == null) {
        // Create a new vote using the form result.
        await widget.repository.createVote(
          Vote(
            voterName: result.voterName,
            team: result.team,
            createdAt: DateTime.now(),
          ),
        );

        _showMessage('Vote created');
      } else {
        // Update the existing vote with the new form values.
        await widget.repository.updateVote(
          vote.copyWith(voterName: result.voterName, team: result.team),
        );

        _showMessage('Vote updated');
      }

      // Reload votes after creating or updating.
      await _loadVotes();

      // After creating a new vote, switch to the voter records page.
      if (vote == null && mounted) {
        setState(() => _selectedPage = 1);
      }
    } catch (error) {
      _showMessage('Operation failed: $error');
    }
  }

  // Deletes a vote after asking the user for confirmation.
  Future<void> _deleteVote(Vote vote) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
        title: const Text('Delete vote?'),
        content: Text('Remove ${vote.voterName}’s vote for ${vote.team}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    // Stop if the user cancels or if the vote has no database id.
    if (shouldDelete != true || vote.id == null) return;

    try {
      // Delete the vote using its id.
      await widget.repository.deleteVote(vote.id!);

      _showMessage('Vote deleted');

      // Reload the list after deletion.
      await _loadVotes();
    } catch (error) {
      _showMessage('Delete failed: $error');
    }
  }

  // Shows a short message at the bottom of the screen.
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // Counts how many votes a specific team has received.
  int _teamTotal(String team) {
    return _votes.where((vote) => vote.team == team).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Top application bar.
      appBar: AppBar(
        title: Text(
          _selectedPage == 0 ? 'World Cup Vote' : 'Voter records',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          // Refreshes the vote list when tapped.
          IconButton(
            tooltip: 'Refresh votes',
            onPressed: _loadVotes,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      // Button for adding a new voter.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openVoteForm,
        icon: const Icon(Icons.add),
        label: const Text('Add voter'),
      ),

      // Bottom navigation bar for switching between Teams and Voters pages.
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedPage,
        onDestinationSelected: (index) {
          setState(() => _selectedPage = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Teams',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Voters',
          ),
        ],
      ),

      // Main page content.
      body: _buildBody(),
    );
  }

  // Builds the body depending on the current loading, error, or page state.
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storage_outlined, size: 52),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadVotes,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    // Show either the teams page or the voters page.
    return _selectedPage == 0 ? _buildTeamsPage() : _buildVotersPage();
  }

  // Builds the page that displays all teams and their vote totals.
  Widget _buildTeamsPage() {
    return RefreshIndicator(
      onRefresh: _loadVotes,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          _buildTeachingBanner(),
          const SizedBox(height: 20),
          Text(
            'Choose a team',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),

          // Builds a card for each team.
          ...teams.entries.map(_buildTeamCard),
        ],
      ),
    );
  }

  // Builds the page that displays all saved voter records.
  Widget _buildVotersPage() {
    return RefreshIndicator(
      onRefresh: _loadVotes,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Summary card showing the number of stored records.
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(Icons.storage_outlined, size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SQLite voter table',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${_votes.length} ${_votes.length == 1 ? 'record' : 'records'} stored locally',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Header row for the voters list.
          Row(
            children: [
              Expanded(
                child: Text(
                  'All voters',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.icon(
                onPressed: _openVoteForm,
                icon: const Icon(Icons.add),
                label: const Text('Create'),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Show an empty state if there are no votes.
          if (_votes.isEmpty) _buildEmptyState(),

          // Build a tile for each vote.
          ..._votes.map(_buildVoteTile),
        ],
      ),
    );
  }

  // Builds an information banner explaining the local SQLite backend.
  Widget _buildTeachingBanner() {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Local SQLite backend',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Every vote is stored on this device. Use the actions below '
                  'to demonstrate Create, Read, Update, and Delete.',
            ),
            const SizedBox(height: 12),

            // Shows CRUD operation labels.
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('C · Create')),
                Chip(label: Text('R · Read')),
                Chip(label: Text('U · Update')),
                Chip(label: Text('D · Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Builds a card for a single team.
  Widget _buildTeamCard(MapEntry<String, String> team) {
    final total = _teamTotal(team.key);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),

          // Opens the vote form with this team pre-selected.
          onTap: () => _openVoteForm(initialTeam: team.key),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Team flag.
                Text(team.value, style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 14),

                // Team name.
                Expanded(
                  child: Text(
                    team.key,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                // Vote count for the team.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$total',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text(total == 1 ? 'vote' : 'votes'),
                  ],
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Builds the message shown when there are no voter records.
  Widget _buildEmptyState() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.ballot_outlined, size: 42),
            SizedBox(height: 8),
            Text('No voter records yet. Tap Create or Add voter.'),
          ],
        ),
      ),
    );
  }

  // Builds a single voter record tile.
  Widget _buildVoteTile(Vote vote) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              // Displays the selected team flag.
              CircleAvatar(
                radius: 24,
                child: Text(
                  teams[vote.team] ?? '⚽',
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: 12),

              // Displays voter details.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vote.voterName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text('Team: ${vote.team}'),

                    // Shows the database id if available.
                    if (vote.id != null)
                      Text(
                        'Database ID: ${vote.id}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),

              // Opens the form to edit this vote.
              IconButton(
                key: ValueKey('edit-${vote.id}'),
                tooltip: 'Edit ${vote.voterName}',
                onPressed: () => _openVoteForm(vote: vote),
                icon: const Icon(Icons.edit_outlined),
              ),

              // Deletes this vote after confirmation.
              IconButton(
                key: ValueKey('delete-${vote.id}'),
                tooltip: 'Delete ${vote.voterName}',
                onPressed: () => _deleteVote(vote),
                color: Theme.of(context).colorScheme.error,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Stores the result returned from the vote form dialog.
class _VoteFormResult {
  const _VoteFormResult({required this.voterName, required this.team});

  // Name entered by the voter.
  final String voterName;

  // Team selected by the voter.
  final String team;
}

// Dialog used for creating or editing a vote.
class _VoteFormDialog extends StatefulWidget {
  const _VoteFormDialog({this.vote, this.initialTeam});

  // Existing vote to edit.
  // If null, the dialog creates a new vote.
  final Vote? vote;

  // Optional team to pre-select when creating a new vote.
  final String? initialTeam;

  @override
  State<_VoteFormDialog> createState() => _VoteFormDialogState();
}

// State class for the vote form dialog.
class _VoteFormDialogState extends State<_VoteFormDialog> {
  // Used to validate the form fields.
  final _formKey = GlobalKey<FormState>();

  // Controls the voter name text field.
  late final TextEditingController _nameController;

  // Stores the currently selected team.
  late String _selectedTeam;

  @override
  void initState() {
    super.initState();

    // If editing, fill the field with the existing voter name.
    _nameController = TextEditingController(text: widget.vote?.voterName);

    // Use the existing vote team, the initial team, or the first team by default.
    _selectedTeam = widget.vote?.team ?? widget.initialTeam ?? teams.keys.first;
  }

  @override
  void dispose() {
    // Dispose the controller to free resources.
    _nameController.dispose();
    super.dispose();
  }

  // Validates the form and returns the entered values to the parent widget.
  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      _VoteFormResult(
        voterName: _nameController.text.trim(),
        team: _selectedTeam,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Determines whether the dialog is creating or editing a vote.
    final isEditing = widget.vote != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit vote' : 'Create vote'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Text field for entering the voter's name.
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Voter name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),

                // Ensures the voter name is not empty.
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the voter’s name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Dropdown for selecting a team.
              DropdownButtonFormField<String>(
                value: _selectedTeam,
                decoration: const InputDecoration(
                  labelText: 'Team',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                items:
                teams.entries
                    .map(
                      (team) => DropdownMenuItem(
                    value: team.key,
                    child: Text('${team.value}  ${team.key}'),
                  ),
                )
                    .toList(),

                // Updates the selected team when the user chooses a new one.
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedTeam = value);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        // Closes the dialog without saving.
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),

        // Saves the new or updated vote.
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Save changes' : 'Save vote'),
        ),
      ],
    );
  }
}