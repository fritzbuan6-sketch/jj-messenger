import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import '../core/chat_themes.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';

/// Suggested word effects (shown as chips until they are added).
const List<WordEffect> kSuggestedEffects = [
  WordEffect('spill the tea', '☕'),
  WordEffect('facts', '💯'),
  WordEffect('goat', '🐐'),
  WordEffect('queen', '👑'),
  WordEffect('fancy', '✨'),
];

Config _emojiConfig(double height) => Config(
      height: height,
      emojiViewConfig: EmojiViewConfig(backgroundColor: AppColors.surface),
      categoryViewConfig: CategoryViewConfig(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.blue,
        iconColor: AppColors.muted,
        iconColorSelected: AppColors.blue,
      ),
      bottomActionBarConfig: BottomActionBarConfig(
        backgroundColor: AppColors.surface,
        buttonColor: AppColors.surface,
        buttonIconColor: AppColors.muted,
      ),
      searchViewConfig: SearchViewConfig(backgroundColor: AppColors.surface),
    );

/// Customize a chat: Themes, Quick reaction, Word effects.
class CustomizeScreen extends StatefulWidget {
  final String chatId;
  final int initialTab;
  const CustomizeScreen({super.key, required this.chatId, this.initialTab = 0});

  @override
  State<CustomizeScreen> createState() => _CustomizeScreenState();
}

class _CustomizeScreenState extends State<CustomizeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
      length: 3, vsync: this, initialIndex: widget.initialTab.clamp(0, 2));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customize'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.blue,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.blue,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800),
          tabs: const [
            Tab(text: 'Themes'),
            Tab(text: 'Quick reaction'),
            Tab(text: 'Word effects'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _ThemesTab(chatId: widget.chatId),
          _QuickReactionTab(chatId: widget.chatId),
          _WordEffectsTab(chatId: widget.chatId),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Themes
class _ThemesTab extends StatefulWidget {
  final String chatId;
  const _ThemesTab({required this.chatId});

  @override
  State<_ThemesTab> createState() => _ThemesTabState();
}

class _ThemesTabState extends State<_ThemesTab> {
  late final Stream<String> _selected = Db.chatThemeStream(widget.chatId);
  String _query = '';

  void _pick(ChatTheme t) {
    Db.setChatTheme(widget.chatId, t.id, t.name);
    Navigator.pop(context, t);
  }

  Widget _tile(ChatTheme t, bool selected) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _pick(t),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: t.isDefault ? AppColors.gradient : t.bubbleGradient,
                  border: Border.all(
                      color: selected ? AppColors.blue : Colors.transparent,
                      width: 3),
                ),
                child: Text(t.emoji, style: const TextStyle(fontSize: 26)),
              ),
              if (t.fresh)
                Positioned(
                  right: -8,
                  top: -4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                        color: AppColors.purple,
                        borderRadius: BorderRadius.circular(8)),
                    child: const Text('NEW',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final q = _query.trim().toLowerCase();
    return StreamBuilder<String>(
      stream: _selected,
      initialData: 'default',
      builder: (context, snap) {
        final current = snap.data ?? 'default';
        Widget grid(List<ChatTheme> items) => GridView.count(
              shrinkWrap: true,
              crossAxisCount: 4,
              mainAxisSpacing: 14,
              crossAxisSpacing: 6,
              childAspectRatio: 0.78,
              physics: const NeverScrollableScrollPhysics(),
              children: [for (final t in items) _tile(t, t.id == current)],
            );
        final results = q.isEmpty
            ? const <ChatTheme>[]
            : kChatThemes
                .where((t) =>
                    t.name.toLowerCase().contains(q) ||
                    t.category.toLowerCase().contains(q))
                .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search ${kChatThemes.length} themes',
                prefixIcon: const Icon(Icons.search, color: AppColors.blue),
                filled: true,
                fillColor: AppColors.field,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none),
              ),
            ),
            if (q.isNotEmpty) ...[
              const SizedBox(height: 14),
              if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                      child: Text('No themes found.',
                          style: TextStyle(color: AppColors.muted))),
                )
              else
                grid(results),
            ] else
              for (final cat in kThemeCategories) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 18, 0, 10),
                  child: Text(cat,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.blue)),
                ),
                grid(kChatThemes.where((t) => t.category == cat).toList()),
              ],
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------- Quick reaction
class _QuickReactionTab extends StatefulWidget {
  final String chatId;
  const _QuickReactionTab({required this.chatId});

  @override
  State<_QuickReactionTab> createState() => _QuickReactionTabState();
}

class _QuickReactionTabState extends State<_QuickReactionTab> {
  late final Stream<ChatPrefs> _prefs = Db.prefsStream(widget.chatId);

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Column(
      children: [
        StreamBuilder<ChatPrefs>(
          stream: _prefs,
          initialData: Db.prefsNow(widget.chatId),
          builder: (context, snap) {
            final current = (snap.data ?? const ChatPrefs()).quickReaction;
            return Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  Text(current, style: const TextStyle(fontSize: 36)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Your quick reaction',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
                        Text('Double-tap a message to react with it',
                            style:
                                TextStyle(color: AppColors.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => EmojiPicker(
              onEmojiSelected: (category, emoji) {
                Db.updatePrefs(
                    widget.chatId, (p) => p.copyWith(quickReaction: emoji.emoji));
                showToast(context, 'Quick reaction set to ${emoji.emoji}');
              },
              config: _emojiConfig(box.maxHeight),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Word effects
class _WordEffectsTab extends StatefulWidget {
  final String chatId;
  const _WordEffectsTab({required this.chatId});

  @override
  State<_WordEffectsTab> createState() => _WordEffectsTabState();
}

class _WordEffectsTabState extends State<_WordEffectsTab> {
  late final Stream<ChatPrefs> _prefs = Db.prefsStream(widget.chatId);
  final TextEditingController _ctrl = TextEditingController();
  String _emoji = '✨';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _add(String rawWord, String emoji) {
    final word = rawWord.trim().toLowerCase();
    if (word.isEmpty) return;
    final current = Db.prefsNow(widget.chatId).effects;
    if (current.any((e) => e.word == word)) {
      showToast(context, '"$word" already has an effect.');
      return;
    }
    if (current.length >= 20) {
      showToast(context, 'You can add up to 20 word effects.');
      return;
    }
    Db.updatePrefs(widget.chatId,
        (p) => p.copyWith(effects: [...p.effects, WordEffect(word, emoji)]));
    showToast(context, 'Effect added: "$word" $emoji');
  }

  void _addTyped() {
    final text = _ctrl.text;
    if (text.trim().isEmpty) return;
    _add(text, _emoji);
    _ctrl.clear();
    FocusScope.of(context).unfocus();
  }

  Future<void> _pickEmoji() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SizedBox(
        height: 330,
        child: EmojiPicker(
          onEmojiSelected: (category, emoji) => Navigator.pop(c, emoji.emoji),
          config: _emojiConfig(330),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _emoji = picked);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return StreamBuilder<ChatPrefs>(
      stream: _prefs,
      initialData: Db.prefsNow(widget.chatId),
      builder: (context, snap) {
        final effects = (snap.data ?? const ChatPrefs()).effects;
        final suggestions = kSuggestedEffects
            .where((s) => !effects.any((e) => e.word == s.word))
            .toList();
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                children: [
                  if (effects.isEmpty) ...[
                    const SizedBox(height: 40),
                    const Center(
                      child: Text('Add effects to your chat',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Pair words that have special meaning with fun effects. '
                      'Everyone will see an animation whenever these words are used.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.muted, fontSize: 15.5, height: 1.35),
                    ),
                    const SizedBox(height: 26),
                  ] else ...[
                    Text('Your word effects',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.muted)),
                    const SizedBox(height: 6),
                    for (final e in effects)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading:
                            Text(e.emoji, style: const TextStyle(fontSize: 28)),
                        title: Text(e.word,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        trailing: IconButton(
                          icon: Icon(Icons.close, color: AppColors.muted),
                          onPressed: () => Db.updatePrefs(
                            widget.chatId,
                            (p) => p.copyWith(
                                effects: p.effects
                                    .where((x) => x.word != e.word)
                                    .toList()),
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                  ],
                  if (suggestions.isNotEmpty)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final s in suggestions)
                          ActionChip(
                            avatar: Text(s.emoji,
                                style: const TextStyle(fontSize: 18)),
                            label: Text(s.word,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            backgroundColor: AppColors.field,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 10),
                            onPressed: () => _add(s.word, s.emoji),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    InkWell(
                      onTap: _pickEmoji,
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: AppColors.field, shape: BoxShape.circle),
                        child: Text(_emoji, style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        onSubmitted: (_) => _addTyped(),
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          hintText: 'Add a word or phrase',
                          filled: true,
                          fillColor: AppColors.field,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 14),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.add_circle,
                                color: AppColors.blue),
                            onPressed: _addTyped,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
