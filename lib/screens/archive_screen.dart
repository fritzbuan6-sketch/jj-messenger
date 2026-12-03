import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'chats_tab.dart';

/// Archived chats and chats you deleted. Deleting here removes a chat for good.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  late final Stream<List<ChatSummary>> _list = Db.archivedSummaries();

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Archive',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<List<ChatSummary>>(
        stream: _list,
        builder: (c, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final list = s.data!;
          if (list.isEmpty) {
            return const SectionEmpty(
                icon: Icons.archive_outlined,
                text: 'Nothing here.\nArchived and deleted chats show up here.');
          }
          return Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(14)),
                child: Text(
                    'Chats you delete are kept here. Tap a profile picture to restore a chat or delete it for good.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13)),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (c, i) =>
                      Divider(height: 1, indent: 84, color: AppColors.divider),
                  itemBuilder: (c, i) =>
                      ChatTile(chat: list[i], archived: true),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
