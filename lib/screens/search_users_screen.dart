import 'package:flutter/material.dart';
import 'users_panel.dart';

class SearchUsersScreen extends StatelessWidget {
  const SearchUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      appBar: AppBar(title: const Text('Search users')),
      body: const UsersPanel(autofocus: true),
    );
  }
}
