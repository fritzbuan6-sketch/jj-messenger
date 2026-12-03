import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'create_group_screen.dart';
import 'users_panel.dart';

class DiscoverTab extends StatelessWidget {
  const DiscoverTab({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Discover',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const CreateGroupScreen())),
            icon: const Icon(Icons.group_add, color: AppColors.purple),
            label: const Text('New group',
                style: TextStyle(color: AppColors.purple)),
          ),
        ],
      ),
      body: const UsersPanel(showOnlineRow: true),
    );
  }
}
