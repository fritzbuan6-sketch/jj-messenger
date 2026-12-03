import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../services/db_service.dart';
import 'common.dart';
import '../core/chat_themes.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';

class MessageBubble extends StatelessWidget {
  final Message m;
  final bool isMe;
  final bool isGroup;
  final ChatTheme? chatTheme;
  final String? reaction;
  final bool pinned;

  const MessageBubble({
    super.key,
    required this.m,
    required this.isMe,
    required this.isGroup,
    this.chatTheme,
    this.reaction,
    this.pinned = false,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final maxW = MediaQuery.of(context).size.width * 0.74;
    final isSticker = m.type == 'sticker';

    if (m.type == 'system') {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.field.withOpacity(0.9),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(m.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
        ),
      );
    }

    // Your own bubbles use the chat theme colors (when a theme is selected).
    final onBubble =
        chatTheme != null && !chatTheme!.isDefault && isMe && !isSticker;
    final fg = onBubble ? Colors.white : AppColors.text;
    final sub = onBubble ? Colors.white70 : AppColors.muted;

    final footer = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (pinned) ...[
          Icon(Icons.push_pin, size: 12, color: sub),
          const SizedBox(width: 4),
        ],
        Text(formatTime(m.time),
            style: TextStyle(fontSize: 11, color: sub)),
        if (isMe && !isGroup) ...[
          const SizedBox(width: 4),
          Icon(m.read ? Icons.done_all : Icons.done,
              size: 15,
              color: m.read ? (onBubble ? Colors.white : AppColors.blue) : sub),
        ],
      ],
    );

    final Widget bubble;
    if (isSticker) {
      bubble = _sticker(footer);
    } else {
      bubble = Container(
        constraints: BoxConstraints(maxWidth: maxW),
        padding: m.type == 'image'
            ? const EdgeInsets.all(4)
            : const EdgeInsets.fromLTRB(14, 9, 14, 7),
        decoration: BoxDecoration(
          color: onBubble
              ? null
              : (isMe ? AppColors.bubbleMe : AppColors.bubbleOther),
          gradient: onBubble ? chatTheme!.bubbleGradient : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isMe ? 20 : 5),
            bottomRight: Radius.circular(isMe ? 5 : 20),
          ),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isGroup && !isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(m.senderName,
                    style: const TextStyle(
                        color: AppColors.purple,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5)),
              ),
            _content(context, fg),
            const SizedBox(height: 3),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: m.type == 'image'
                    ? const EdgeInsets.only(right: 8, bottom: 2)
                    : EdgeInsets.zero,
                child: footer,
              ),
            ),
          ],
        ),
      );
    }

    final withReaction = reaction == null
        ? bubble
        : Column(
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              bubble,
              Transform.translate(
                offset: const Offset(0, -8),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.divider),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 4,
                          offset: Offset(0, 2)),
                    ],
                  ),
                  child: Text(reaction!, style: const TextStyle(fontSize: 15)),
                ),
              ),
            ],
          );

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: withReaction,
      ),
    );
  }

  Widget _content(BuildContext context, Color fg) {
    switch (m.type) {
      case 'image':
        return GestureDetector(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => ImageViewerScreen(url: m.url, title: m.senderName))),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Builder(builder: (c) {
              final b = Db.bytesFor(m.url);
              if (b == null) {
                return Container(
                    width: 220,
                    height: 220,
                    color: AppColors.lightBlue,
                    child: Icon(Icons.broken_image, color: AppColors.muted));
              }
              return Image.memory(b, width: 220, height: 220, fit: BoxFit.cover);
            }),
          ),
        );
      case 'file':
        return InkWell(
          onTap: () => showToast(
              context, 'File downloads are not available yet.'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: AppColors.blue.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.insert_drive_file,
                    color: AppColors.blue),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(m.fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
      case 'voice':
        return VoiceBubble(url: m.url, duration: m.duration);
      default:
        return Text(m.text,
            style: TextStyle(fontSize: 16, color: fg));
    }
  }

  Widget _sticker(Widget footer) {
    final parts = m.text.split('|');
    final emoji = parts.first;
    final caption = parts.length > 1 ? parts[1] : '';
    return Column(
      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (isGroup && !isMe)
          Text(m.senderName,
              style: const TextStyle(
                  color: AppColors.purple,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5)),
        Text(emoji, style: const TextStyle(fontSize: 76)),
        if (caption.isNotEmpty)
          ShaderMask(
            shaderCallback: (r) => AppColors.gradient.createShader(r),
            child: Text(caption.toUpperCase(),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic)),
          ),
        footer,
      ],
    );
  }
}

class VoiceBubble extends StatefulWidget {
  final String url;
  final int duration;
  const VoiceBubble({super.key, required this.url, required this.duration});

  @override
  State<VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<VoiceBubble> {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription> _subs = [];
  bool _playing = false;
  Duration _pos = Duration.zero;

  @override
  void initState() {
    super.initState();
    _subs.add(_player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _playing = s == PlayerState.playing);
    }));
    _subs.add(_player.onPositionChanged.listen((d) {
      if (mounted) setState(() => _pos = d);
    }));
    _subs.add(_player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _pos = Duration.zero);
    }));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
    } else if (_pos == Duration.zero) {
      final bytes = Db.bytesFor(widget.url);
      if (bytes != null) await _player.play(BytesSource(bytes));
    } else {
      await _player.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final total = widget.duration <= 0 ? 1 : widget.duration;
    final progress = (_pos.inMilliseconds / (total * 1000)).clamp(0.0, 1.0);
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          InkWell(
            onTap: _toggle,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                  gradient: AppColors.gradient, shape: BoxShape.circle),
              child: Icon(_playing ? Icons.pause : Icons.play_arrow,
                  color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: Colors.white70,
                color: AppColors.blue,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatDuration(_playing || _pos > Duration.zero
                ? _pos.inSeconds
                : widget.duration),
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class ImageViewerScreen extends StatelessWidget {
  final String url;
  final String title;
  const ImageViewerScreen({super.key, required this.url, required this.title});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(title),
        ),
        body: Center(
          child: InteractiveViewer(
            child: Db.bytesFor(url) == null
                ? const Icon(Icons.broken_image, color: Colors.white54, size: 64)
                : Image.memory(Db.bytesFor(url)!, fit: BoxFit.contain),
          ),
        ),
      );
  }
}
