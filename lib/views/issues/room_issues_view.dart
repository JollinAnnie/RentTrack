import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/room_issue.dart';
import '../widgets/blue_cards.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_validators.dart';

class RoomIssuesPage extends StatefulWidget {
  const RoomIssuesPage({super.key, required this.controller});
  final RentTrackController controller;

  @override
  State<RoomIssuesPage> createState() => _RoomIssuesPageState();
}

class _RoomIssuesPageState extends State<RoomIssuesPage> {
  late Stream<List<RoomIssue>> issues = widget.controller.watchRoomIssues();
  bool hideResolved = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return StreamBuilder<List<RoomIssue>>(
      stream: issues,
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        final visible = reports.where(
          (issue) => !hideResolved || issue.status != IssueStatus.resolved,
        );
        return FormPage(
          title: 'Room reports',
          children: [
            if (!controller.landlord) ...[
              FilledButton.icon(
                onPressed: () =>
                    openPage(context, RoomIssueForm(controller: controller)),
                icon: const Icon(Icons.add_comment_outlined),
                label: const Text('New room report'),
              ),
              const SizedBox(height: 16),
            ] else if (reports.isNotEmpty)
              SwitchListTile(
                title: const Text('Show open reports only'),
                value: hideResolved,
                onChanged: (value) => setState(() => hideResolved = value),
              ),
            if (snapshot.hasError)
              EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Reports unavailable',
                message: 'Check your connection and try again.',
                action: OutlinedButton(
                  onPressed: () =>
                      setState(() => issues = controller.watchRoomIssues()),
                  child: const Text('Retry'),
                ),
              )
            else if (!snapshot.hasData)
              const Center(child: CircularProgressIndicator())
            else if (visible.isEmpty)
              BlueListTile(
                icon: Icons.handyman_outlined,
                title: hideResolved ? 'No open reports' : 'No reports yet',
                subtitle: controller.landlord
                    ? 'Boarder reports will appear here.'
                    : 'Track your reports and replies here.',
              )
            else
              for (final issue in visible) ...[
                IssueCard(
                  issue: issue,
                  onUpdate: controller.landlord
                      ? () => openPage(
                          context,
                          RoomIssueForm(controller: controller, issue: issue),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
              ],
            if (snapshot.hasData && !snapshot.hasError) ...[
              const SizedBox(height: 8),
              _SampleRoomReport(expanded: reports.isEmpty),
            ],
          ],
        );
      },
    );
  }
}

class _SampleRoomReport extends StatelessWidget {
  const _SampleRoomReport({required this.expanded});

  final bool expanded;

  static final _example = RoomIssue(
    id: 'example',
    email: '',
    boarder: 'Sample boarder',
    houseId: '',
    house: 'Sample Boarding House',
    room: '204',
    subject: 'Loose door handle',
    description: 'The room door handle wiggles and is difficult to turn.',
    createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    status: IssueStatus.inProgress,
    reply: 'I’ve scheduled a repair. I’ll confirm the time with you.',
  );

  @override
  Widget build(BuildContext context) => Material(
    color: glassWhite,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Colors.white),
    ),
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      initiallyExpanded: expanded,
      leading: const BlueIconTile(Icons.article_outlined),
      title: const Text(
        'Sample room report',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      shape: const Border(),
      collapsedShape: const Border(),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: [IssueCard(issue: _example, isExample: true)],
    ),
  );
}

class IssueCard extends StatelessWidget {
  const IssueCard({
    super.key,
    required this.issue,
    this.onUpdate,
    this.isExample = false,
  });
  final RoomIssue issue;
  final VoidCallback? onUpdate;
  final bool isExample;

  @override
  Widget build(BuildContext context) {
    final (tone, fill, symbol) = switch (issue.status) {
      IssueStatus.submitted => (
        blue,
        paleBlue,
        Icons.mark_chat_unread_outlined,
      ),
      IssueStatus.inProgress => (
        const Color(0xff824209),
        const Color(0xfffff1d5),
        Icons.handyman_outlined,
      ),
      IssueStatus.resolved => (
        const Color(0xff126343),
        const Color(0xffdef7eb),
        Icons.check_circle_outline,
      ),
    };
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(
                avatar: Icon(symbol, color: tone, size: 16),
                backgroundColor: fill,
                side: BorderSide.none,
                label: Text(
                  issue.status.label,
                  style: TextStyle(color: tone, fontWeight: FontWeight.w700),
                ),
              ),
              if (!isExample)
                Text(
                  dateLabel(issue.createdAt),
                  style: const TextStyle(color: muted),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            issue.subject,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${issue.house} · Room ${issue.room}',
            style: const TextStyle(color: muted),
          ),
          if (onUpdate != null)
            Text(
              '${issue.boarder} · ${issue.email}',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          const SizedBox(height: 12),
          Text(issue.description),
          if (issue.reply.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: paleBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Landlord reply',
                    style: TextStyle(color: blue, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(issue.reply),
                ],
              ),
            ),
          ],
          if (onUpdate != null)
            TextButton.icon(
              onPressed: onUpdate,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Update report'),
            ),
        ],
      ),
    );
  }
}

class RoomIssueForm extends StatefulWidget {
  const RoomIssueForm({super.key, required this.controller, this.issue});
  final RentTrackController controller;
  final RoomIssue? issue;

  @override
  State<RoomIssueForm> createState() => _RoomIssueFormState();
}

class _RoomIssueFormState extends State<RoomIssueForm> {
  final form = GlobalKey<FormState>();
  final subject = TextEditingController();
  final description = TextEditingController();
  late final reply = TextEditingController(text: widget.issue?.reply);
  late IssueStatus status = widget.issue?.status ?? IssueStatus.submitted;
  bool saving = false;

  @override
  void dispose() {
    subject.dispose();
    description.dispose();
    reply.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      if (widget.issue case final RoomIssue issue) {
        await widget.controller.updateRoomIssue(issue.id, status, reply.text);
      } else {
        await widget.controller.submitRoomIssue(subject.text, description.text);
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => saving = false);
      showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.issue;
    final tenant = widget.controller.currentBoarder;
    return FormPage(
      title: editing == null ? 'New room report' : 'Update report',
      children: [
        if (editing != null)
          IssueCard(issue: editing)
        else if (tenant != null)
          InfoNote(
            icon: Icons.meeting_room_outlined,
            text:
                '${widget.controller.houseName(tenant.houseId)} · Room ${tenant.room}',
          ),
        const SizedBox(height: 16),
        Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (editing == null) ...[
                TextFormField(
                  controller: subject,
                  maxLength: 80,
                  validator: requiredText,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'e.g. Leaking faucet',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: description,
                  maxLength: 1200,
                  minLines: 4,
                  maxLines: 7,
                  validator: requiredText,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'What happened?',
                  ),
                ),
              ] else ...[
                DropdownButtonFormField<IssueStatus>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: IssueStatus.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => status = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reply,
                  maxLength: 1200,
                  minLines: 3,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Reply to boarder',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: saving ? null : save,
                icon: Icon(
                  editing == null ? Icons.send_outlined : Icons.check_rounded,
                ),
                label: Text(editing == null ? 'Send report' : 'Save update'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
