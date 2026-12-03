import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';

/// A selectable look for one conversation (like Messenger chat themes).
class ChatTheme {
  final String id;
  final String name;
  final String emoji;
  final String category;
  final bool fresh; // shows a NEW badge
  final List<Color> light; // background gradient in light mode
  final List<Color> dark; // background gradient in dark mode
  final List<Color> bubble; // gradient for your own bubbles
  final List<String> pattern; // faint emojis printed on the background
  final List<String> burst; // emojis that fall when the theme is chosen
  final double patternStrength;

  const ChatTheme({
    required this.id,
    required this.name,
    required this.emoji,
    required this.category,
    this.fresh = false,
    required this.light,
    required this.dark,
    this.bubble = const [],
    this.pattern = const [],
    this.burst = const [],
    this.patternStrength = 1.0,
  });

  bool get isDefault => id == 'default';

  List<Color> get background => AppColors.dark ? dark : light;

  LinearGradient get bubbleGradient => LinearGradient(
        colors: bubble.length == 1 ? [bubble[0], bubble[0]] : bubble,
      );
}

const List<String> kThemeCategories = [
  'Basic',
  'Celebrations',
  'Trending 2026',
  'Holidays & Seasons',
  'Aesthetics',
  'Nature & Chill',
  'Sports',
  'Food & Drinks',
  'Travel & Places',
  'Cute & Friends',
  'Music & Vibes',
  'Fun',
];

const List<ChatTheme> kChatThemes = [
  // ---------------- Basic ----------------
  ChatTheme(
    id: 'default',
    name: 'Default',
    emoji: '💬',
    category: 'Basic',
    light: [Color(0xFFF4F8FF), Color(0xFFE9F0FF), Color(0xFFF3ECFF)],
    dark: [Color(0xFF0D1220), Color(0xFF101A33), Color(0xFF16112B)],
    pattern: ['💬', '✨', '💙', '🙂', '💜'],
    patternStrength: 0.6,
  ),

  // ---------------- Celebrations ----------------
  ChatTheme(
    id: 'birthday',
    name: 'Happy Birthday',
    emoji: '🎂',
    category: 'Celebrations',
    light: [Color(0xFFFFF0F6), Color(0xFFFFE1EE), Color(0xFFFFF4CC)],
    dark: [Color(0xFF2A1230), Color(0xFF3B1747), Color(0xFF2C1B2F)],
    bubble: [Color(0xFFFF4F9A), Color(0xFFFF9A3D)],
    pattern: ['🎂', '🎈', '🎉', '🎁', '🎊'],
    burst: ['🎉', '🎊', '🎈', '🎂', '✨'],
  ),
  ChatTheme(
    id: 'newyear',
    name: 'New Year',
    emoji: '🎆',
    category: 'Celebrations',
    fresh: true,
    light: [Color(0xFFFFF8E1), Color(0xFFFFEFC2), Color(0xFFFFE0B2)],
    dark: [Color(0xFF0B0B1A), Color(0xFF1A1530), Color(0xFF2A1C10)],
    bubble: [Color(0xFFFF8F00), Color(0xFFE65100)],
    pattern: ['🎆', '🎇', '✨', '🥂', '🎊'],
    burst: ['🎆', '🎇', '✨', '🎉', '🥂'],
  ),
  ChatTheme(
    id: 'christmas',
    name: 'Christmas',
    emoji: '🎄',
    category: 'Celebrations',
    light: [Color(0xFFE8F5E9), Color(0xFFFFEBEE)],
    dark: [Color(0xFF0E2418), Color(0xFF2A1015)],
    bubble: [Color(0xFFC62828), Color(0xFF2E7D32)],
    pattern: ['🎄', '🎅', '⭐', '🎁', '❄️'],
    burst: ['❄️', '⭐', '🎄', '🎁'],
  ),
  ChatTheme(
    id: 'parol',
    name: 'Parol',
    emoji: '⭐',
    category: 'Celebrations',
    fresh: true,
    light: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
    dark: [Color(0xFF2A1305), Color(0xFF3D1A0A)],
    bubble: [Color(0xFFFF8F00), Color(0xFFD84315)],
    pattern: ['⭐', '🎄', '🔔', '🎁', '🌟'],
    burst: ['⭐', '🌟', '✨', '🔔'],
  ),
  ChatTheme(
    id: 'halloween',
    name: 'Halloween',
    emoji: '🎃',
    category: 'Celebrations',
    light: [Color(0xFFF3E5F5), Color(0xFFFFE0B2)],
    dark: [Color(0xFF140A1F), Color(0xFF2A1233)],
    bubble: [Color(0xFFFF6D00), Color(0xFF7B1FA2)],
    pattern: ['🎃', '👻', '🦇', '🕸️', '🍬'],
    burst: ['🎃', '👻', '🦇'],
  ),
  ChatTheme(
    id: 'graduation',
    name: 'Graduation',
    emoji: '🎓',
    category: 'Celebrations',
    light: [Color(0xFFE8EAF6), Color(0xFFFFF8E1)],
    dark: [Color(0xFF0E1330), Color(0xFF1A1B3A)],
    bubble: [Color(0xFF283593), Color(0xFFF9A825)],
    pattern: ['🎓', '📚', '🏆', '⭐'],
    burst: ['🎓', '🎉', '⭐', '🎊'],
  ),
  ChatTheme(
    id: 'wedding',
    name: 'Wedding',
    emoji: '💍',
    category: 'Celebrations',
    light: [Color(0xFFF8F4FF), Color(0xFFFFF0F5)],
    dark: [Color(0xFF1E1726), Color(0xFF2B2030)],
    bubble: [Color(0xFFA1556B), Color(0xFFD18B93)],
    pattern: ['💍', '💐', '🕊️', '🥂', '🤍'],
    burst: ['🤍', '💐', '🕊️', '✨'],
  ),
  ChatTheme(
    id: 'love',
    name: 'Love',
    emoji: '❤️',
    category: 'Celebrations',
    light: [Color(0xFFFFEEF2), Color(0xFFFFD9E3)],
    dark: [Color(0xFF2B1020), Color(0xFF3A1228)],
    bubble: [Color(0xFFE91E63), Color(0xFFFF5C8A)],
    pattern: ['❤️', '💕', '💖', '🌹'],
    burst: ['❤️', '💕', '💖'],
  ),

  // ---------------- Trending 2026 ----------------
  ChatTheme(
    id: 'cyberpunk',
    name: 'Cyberpunk',
    emoji: '🌆',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFEDE7FF), Color(0xFFE0F7FA)],
    dark: [Color(0xFF0A0014), Color(0xFF12002B), Color(0xFF001F2B)],
    bubble: [Color(0xFFFF2E93), Color(0xFF7C4DFF)],
    pattern: ['⚡', '🤖', '💾', '🌆', '🔮'],
    burst: ['⚡', '✨', '💥'],
  ),
  ChatTheme(
    id: 'y2k',
    name: 'Y2K',
    emoji: '💿',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFE3F2FD), Color(0xFFFCE4EC), Color(0xFFEDE7F6)],
    dark: [Color(0xFF10172B), Color(0xFF24142B)],
    bubble: [Color(0xFF42A5F5), Color(0xFFF06292)],
    pattern: ['💿', '🦋', '⭐', '💖', '📀'],
    burst: ['💿', '🦋', '✨', '💖'],
  ),
  ChatTheme(
    id: 'coquette',
    name: 'Coquette',
    emoji: '🎀',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)],
    dark: [Color(0xFF2B1620), Color(0xFF351A28)],
    bubble: [Color(0xFFEC6A9B), Color(0xFFE0457B)],
    pattern: ['🎀', '🌷', '🍒', '💗', '🧁'],
    burst: ['🎀', '🌷', '💗'],
  ),
  ChatTheme(
    id: 'aurora',
    name: 'Aurora',
    emoji: '🌠',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFE0F7FA), Color(0xFFE8F5E9), Color(0xFFEDE7F6)],
    dark: [Color(0xFF04121F), Color(0xFF062B2B), Color(0xFF150B33)],
    bubble: [Color(0xFF00A58E), Color(0xFF7C4DFF)],
    pattern: ['✨', '🌠', '❄️', '🌿'],
    burst: ['✨', '🌠', '❄️'],
  ),
  ChatTheme(
    id: 'ai',
    name: 'Future AI',
    emoji: '🤖',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFE3F2FD), Color(0xFFEDE7F6)],
    dark: [Color(0xFF061024), Color(0xFF0E1A3F)],
    bubble: [Color(0xFF2962FF), Color(0xFF7E57C2)],
    pattern: ['🤖', '🧠', '💡', '✨', '📡'],
    burst: ['✨', '💡', '🤖'],
  ),
  ChatTheme(
    id: 'idol',
    name: 'Idol',
    emoji: '🎤',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFF3E5F5), Color(0xFFFCE4EC)],
    dark: [Color(0xFF1A0B2E), Color(0xFF2A0F3D)],
    bubble: [Color(0xFFAA00FF), Color(0xFFFF4081)],
    pattern: ['🎤', '💜', '🎶', '✨', '⭐'],
    burst: ['💜', '🎶', '✨', '⭐'],
  ),
  ChatTheme(
    id: 'lofi',
    name: 'Lo-fi Rain',
    emoji: '🌧️',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFECEFF1), Color(0xFFE8EAF6)],
    dark: [Color(0xFF0F1620), Color(0xFF1A2233)],
    bubble: [Color(0xFF546E7A), Color(0xFF7986CB)],
    pattern: ['🌧️', '☕', '🎧', '📚', '🌙'],
    burst: ['💧', '☕', '🎧'],
  ),
  ChatTheme(
    id: 'cloud',
    name: 'Soft Cloud',
    emoji: '☁️',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFFAFAF7), Color(0xFFF1F3F8)],
    dark: [Color(0xFF141821), Color(0xFF1B2030)],
    bubble: [Color(0xFF6B7FA3), Color(0xFF8E9AAF)],
    pattern: ['☁️', '🤍', '🕊️', '✨'],
    burst: ['☁️', '🤍', '✨'],
  ),
  ChatTheme(
    id: 'matcha',
    name: 'Matcha',
    emoji: '🍵',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFF1F8E9), Color(0xFFE8F5E9)],
    dark: [Color(0xFF0F1F14), Color(0xFF15291B)],
    bubble: [Color(0xFF689F38), Color(0xFF2E7D32)],
    pattern: ['🍵', '🌿', '🍃', '🍡'],
    burst: ['🍃', '🌿', '🍵'],
  ),
  ChatTheme(
    id: 'mocha',
    name: 'Mocha',
    emoji: '☕',
    category: 'Trending 2026',
    fresh: true,
    light: [Color(0xFFF5EBE0), Color(0xFFEFE0D0)],
    dark: [Color(0xFF1E1410), Color(0xFF2B1D17)],
    bubble: [Color(0xFF8D6E63), Color(0xFF5D4037)],
    pattern: ['☕', '🥐', '🍫', '🤎'],
    burst: ['☕', '🤎', '🍫'],
  ),

  // ---------------- Nature & Chill ----------------
  ChatTheme(
    id: 'ocean',
    name: 'Ocean',
    emoji: '🌊',
    category: 'Nature & Chill',
    light: [Color(0xFFE6F6FF), Color(0xFFCBEAFF)],
    dark: [Color(0xFF081C33), Color(0xFF0B2B4D)],
    bubble: [Color(0xFF0288D1), Color(0xFF26A69A)],
    pattern: ['🌊', '🐚', '🐠', '⚓'],
    burst: ['💧', '🐠', '🌊'],
  ),
  ChatTheme(
    id: 'sunset',
    name: 'Sunset',
    emoji: '🌅',
    category: 'Nature & Chill',
    light: [Color(0xFFFFF3E0), Color(0xFFFFE0E6), Color(0xFFF3E5F5)],
    dark: [Color(0xFF2A1428), Color(0xFF3A1A2A), Color(0xFF1E1B3A)],
    bubble: [Color(0xFFFF7043), Color(0xFFE91E63)],
    pattern: ['🌅', '🌴', '🕊️', '✨'],
    burst: ['✨', '🌅', '🕊️'],
  ),
  ChatTheme(
    id: 'tropical',
    name: 'Tropical',
    emoji: '🌴',
    category: 'Nature & Chill',
    fresh: true,
    light: [Color(0xFFE0F7FA), Color(0xFFFFF9C4)],
    dark: [Color(0xFF04222B), Color(0xFF123320)],
    bubble: [Color(0xFF00ACC1), Color(0xFF43A047)],
    pattern: ['🌴', '🥭', '🍍', '🏖️', '🐚'],
    burst: ['🌴', '🥭', '🍍', '🌺'],
  ),
  ChatTheme(
    id: 'summer',
    name: 'Summer',
    emoji: '☀️',
    category: 'Nature & Chill',
    light: [Color(0xFFFFFDE7), Color(0xFFFFF3C4)],
    dark: [Color(0xFF2A2208), Color(0xFF33280A)],
    bubble: [Color(0xFFF57C00), Color(0xFFEF5350)],
    pattern: ['☀️', '🍦', '🕶️', '🌊', '🍉'],
    burst: ['☀️', '🍦', '🍉', '🌊'],
  ),
  ChatTheme(
    id: 'sakura',
    name: 'Sakura',
    emoji: '🌸',
    category: 'Nature & Chill',
    light: [Color(0xFFFFF1F5), Color(0xFFFCE4EC)],
    dark: [Color(0xFF2A1620), Color(0xFF331A26)],
    bubble: [Color(0xFFEC6A9B), Color(0xFFBA68C8)],
    pattern: ['🌸', '🌷', '🍡', '🌸'],
    burst: ['🌸', '🌸', '🌷'],
  ),
  ChatTheme(
    id: 'autumn',
    name: 'Autumn',
    emoji: '🍂',
    category: 'Nature & Chill',
    light: [Color(0xFFFFF3E0), Color(0xFFFBE9E7)],
    dark: [Color(0xFF231409), Color(0xFF2E1A0F)],
    bubble: [Color(0xFFE65100), Color(0xFF8D4B1F)],
    pattern: ['🍂', '🍁', '🌰', '🍄'],
    burst: ['🍂', '🍁', '🍂'],
  ),
  ChatTheme(
    id: 'forest',
    name: 'Forest',
    emoji: '🌲',
    category: 'Nature & Chill',
    light: [Color(0xFFE8F5E9), Color(0xFFDCEDC8)],
    dark: [Color(0xFF0A1A12), Color(0xFF102618)],
    bubble: [Color(0xFF2E7D32), Color(0xFF00796B)],
    pattern: ['🌲', '🍄', '🦌', '🍃'],
    burst: ['🍃', '🌲', '🦋'],
  ),

  // ---------------- Fun ----------------
  ChatTheme(
    id: 'galaxy',
    name: 'Galaxy',
    emoji: '🌌',
    category: 'Fun',
    light: [Color(0xFFEDE7F6), Color(0xFFE0E8FF)],
    dark: [Color(0xFF0A0820), Color(0xFF1B1040)],
    bubble: [Color(0xFF5E35B1), Color(0xFF1E88E5)],
    pattern: ['⭐', '🌙', '✨', '🚀'],
    burst: ['⭐', '✨', '🌙'],
  ),
  ChatTheme(
    id: 'gamer',
    name: 'Gamer',
    emoji: '🎮',
    category: 'Fun',
    fresh: true,
    light: [Color(0xFFE8EAF6), Color(0xFFE0F2F1)],
    dark: [Color(0xFF070B14), Color(0xFF0C1830), Color(0xFF091F1A)],
    bubble: [Color(0xFF00A152), Color(0xFF6200EA)],
    pattern: ['🎮', '👾', '🕹️', '⚡', '🏆'],
    burst: ['👾', '🎮', '⚡', '🏆'],
  ),
  ChatTheme(
    id: 'football',
    name: 'Football',
    emoji: '⚽',
    category: 'Fun',
    fresh: true,
    light: [Color(0xFFE8F5E9), Color(0xFFF1F8E9)],
    dark: [Color(0xFF08200F), Color(0xFF0D2E17)],
    bubble: [Color(0xFF2E7D32), Color(0xFF1565C0)],
    pattern: ['⚽', '🥅', '🏆', '🎽', '🥇'],
    burst: ['⚽', '🏆', '🎉'],
  ),
  ChatTheme(
    id: 'candy',
    name: 'Candy',
    emoji: '🧁',
    category: 'Fun',
    light: [Color(0xFFFFF0F7), Color(0xFFEAF4FF), Color(0xFFFFFBE6)],
    dark: [Color(0xFF231629), Color(0xFF16212E)],
    bubble: [Color(0xFFF06292), Color(0xFF5C8DFF)],
    pattern: ['🧁', '🍭', '🌈', '🦄', '🍩'],
    burst: ['🍭', '🌈', '🧁', '🦄'],
  ),
  ChatTheme(
    id: 'pets',
    name: 'Pets',
    emoji: '🐱',
    category: 'Fun',
    light: [Color(0xFFFFF8E1), Color(0xFFFFECE0)],
    dark: [Color(0xFF211710), Color(0xFF2B1F14)],
    bubble: [Color(0xFFF4511E), Color(0xFFFB8C00)],
    pattern: ['🐱', '🐾', '🐶', '🦴', '🐟'],
    burst: ['🐾', '🐱', '🐶'],
  ),

  // ---------------- More themes ----------------
  ChatTheme(
    id: 'valentine',
    name: 'Valentine',
    emoji: '💘',
    category: 'Holidays & Seasons',
    light: [Color(0xFFFFEAF0), Color(0xFFFFD1DE)],
    dark: [Color(0xFF2E0F1B), Color(0xFF45142A)],
    bubble: [Color(0xFFD81B60), Color(0xFFFF4D79)],
    pattern: ['💘', '💌', '🌹', '💞', '🍫'],
    burst: ['💘', '💌', '🌹', '💞'],
  ),
  ChatTheme(
    id: 'cny',
    name: 'Year of the Horse',
    emoji: '🐎',
    category: 'Holidays & Seasons',
    fresh: true,
    light: [Color(0xFFFFF1E0), Color(0xFFFFD9D0)],
    dark: [Color(0xFF2B0A0A), Color(0xFF3D1308)],
    bubble: [Color(0xFFC62828), Color(0xFFE65100)],
    pattern: ['🐎', '🧧', '🏮', '🧨', '🎆'],
    burst: ['🧧', '🏮', '🎆', '🐎'],
  ),
  ChatTheme(
    id: 'easter',
    name: 'Easter',
    emoji: '🐣',
    category: 'Holidays & Seasons',
    light: [Color(0xFFFFFBE6), Color(0xFFE8F5E9)],
    dark: [Color(0xFF1F2A14), Color(0xFF2B2A12)],
    bubble: [Color(0xFF7CB342), Color(0xFFFB8C00)],
    pattern: ['🐣', '🐰', '🥚', '🌷', '🌼'],
    burst: ['🐣', '🥚', '🌷', '🐰'],
  ),
  ChatTheme(
    id: 'ramadan',
    name: 'Ramadan',
    emoji: '🌙',
    category: 'Holidays & Seasons',
    light: [Color(0xFFE0F2F1), Color(0xFFFFF8E1)],
    dark: [Color(0xFF06201F), Color(0xFF0D2B2A)],
    bubble: [Color(0xFF00796B), Color(0xFFB8860B)],
    pattern: ['🌙', '⭐', '🕌', '🏮', '🌴'],
    burst: ['🌙', '⭐', '✨', '🏮'],
  ),
  ChatTheme(
    id: 'mothers',
    name: "Mother's Day",
    emoji: '💐',
    category: 'Holidays & Seasons',
    light: [Color(0xFFFFF0F5), Color(0xFFFDE7EF)],
    dark: [Color(0xFF2B1620), Color(0xFF3A1C2B)],
    bubble: [Color(0xFFD81B60), Color(0xFFEC407A)],
    pattern: ['💐', '🌷', '💖', '🌸', '🎀'],
    burst: ['💐', '🌷', '💖'],
  ),
  ChatTheme(
    id: 'fathers',
    name: "Father's Day",
    emoji: '👔',
    category: 'Holidays & Seasons',
    light: [Color(0xFFE8EEF7), Color(0xFFE3F2FD)],
    dark: [Color(0xFF0C1626), Color(0xFF12233B)],
    bubble: [Color(0xFF1E4FA8), Color(0xFF37474F)],
    pattern: ['👔', '🛠️', '⚽', '🎣', '🏆'],
    burst: ['🏆', '⭐', '👔'],
  ),
  ChatTheme(
    id: 'thanksgiving',
    name: 'Thanksgiving',
    emoji: '🦃',
    category: 'Holidays & Seasons',
    light: [Color(0xFFFFF3E0), Color(0xFFFBE9E7)],
    dark: [Color(0xFF2B1708), Color(0xFF3A2010)],
    bubble: [Color(0xFFBF5B04), Color(0xFF8D4B1F)],
    pattern: ['🦃', '🍂', '🥧', '🌽', '🍁'],
    burst: ['🍂', '🍁', '🥧', '🦃'],
  ),
  ChatTheme(
    id: 'diwali',
    name: 'Diwali',
    emoji: '🪔',
    category: 'Holidays & Seasons',
    light: [Color(0xFFFFF3E0), Color(0xFFFCE4EC)],
    dark: [Color(0xFF2A1005), Color(0xFF3B0F2B)],
    bubble: [Color(0xFFE65100), Color(0xFFAD1457)],
    pattern: ['🪔', '✨', '🎆', '🌼', '🧡'],
    burst: ['🪔', '✨', '🎆'],
  ),
  ChatTheme(
    id: 'freedom',
    name: 'Araw ng Kalayaan',
    emoji: '☀️',
    category: 'Holidays & Seasons',
    light: [Color(0xFFE3F2FD), Color(0xFFFFF8E1)],
    dark: [Color(0xFF0A1A38), Color(0xFF2A1414)],
    bubble: [Color(0xFF1565C0), Color(0xFFC62828)],
    pattern: ['☀️', '⭐', '🎉', '🕊️', '🎆'],
    burst: ['⭐', '🎆', '🎉', '🕊️'],
  ),
  ChatTheme(
    id: 'flores',
    name: 'Flores de Mayo',
    emoji: '🌺',
    category: 'Holidays & Seasons',
    light: [Color(0xFFFFF0F5), Color(0xFFFFF8E1)],
    dark: [Color(0xFF2A1226), Color(0xFF33200F)],
    bubble: [Color(0xFFD81B60), Color(0xFFF57C00)],
    pattern: ['🌺', '🌸', '🌼', '🕯️', '🌹'],
    burst: ['🌺', '🌸', '🌼'],
  ),
  ChatTheme(
    id: 'spring',
    name: 'Spring',
    emoji: '🌷',
    category: 'Holidays & Seasons',
    light: [Color(0xFFF1F8E9), Color(0xFFFCE4EC)],
    dark: [Color(0xFF112010), Color(0xFF2A1624)],
    bubble: [Color(0xFF558B2F), Color(0xFFEC6A9B)],
    pattern: ['🌷', '🌼', '🦋', '🌱', '🐝'],
    burst: ['🌷', '🌼', '🦋'],
  ),
  ChatTheme(
    id: 'rainy',
    name: 'Tag-ulan',
    emoji: '☔',
    category: 'Holidays & Seasons',
    light: [Color(0xFFE3EEF7), Color(0xFFE8EAF6)],
    dark: [Color(0xFF0B1520), Color(0xFF141F33)],
    bubble: [Color(0xFF3F6E9A), Color(0xFF5C6BC0)],
    pattern: ['☔', '🌧️', '🐸', '☕', '🍂'],
    burst: ['💧', '☔', '🐸'],
  ),
  ChatTheme(
    id: 'winter',
    name: 'Winter',
    emoji: '⛄',
    category: 'Holidays & Seasons',
    light: [Color(0xFFE8F4FD), Color(0xFFF3F7FB)],
    dark: [Color(0xFF0A1624), Color(0xFF12263B)],
    bubble: [Color(0xFF2F6FA3), Color(0xFF4E7CC0)],
    pattern: ['⛄', '❄️', '🧣', '☕', '🧤'],
    burst: ['❄️', '⛄', '✨'],
  ),
  ChatTheme(
    id: 'pride',
    name: 'Pride',
    emoji: '🌈',
    category: 'Holidays & Seasons',
    light: [Color(0xFFFFF0F5), Color(0xFFE8F4FD)],
    dark: [Color(0xFF1B1230), Color(0xFF12212E)],
    bubble: [Color(0xFFE91E63), Color(0xFF7C4DFF)],
    pattern: ['🌈', '💖', '✨', '🦄', '💛'],
    burst: ['🌈', '💖', '✨', '🦄'],
  ),
  ChatTheme(
    id: 'cottagecore',
    name: 'Cottagecore',
    emoji: '🌼',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFF1F8E9), Color(0xFFFFF8E1)],
    dark: [Color(0xFF17210F), Color(0xFF23200F)],
    bubble: [Color(0xFF6B8E3A), Color(0xFFB7791F)],
    pattern: ['🌼', '🍄', '🐝', '🧺', '🌿'],
    burst: ['🌼', '🌿', '🐝', '🍄'],
  ),
  ChatTheme(
    id: 'darkacademia',
    name: 'Dark Academia',
    emoji: '📜',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFEFE6DA), Color(0xFFE3D5C3)],
    dark: [Color(0xFF1A130E), Color(0xFF261B13)],
    bubble: [Color(0xFF6D4C41), Color(0xFF3E2723)],
    pattern: ['📜', '🕯️', '📚', '🖋️', '🗝️'],
    burst: ['📜', '🕯️', '📚', '🍂'],
  ),
  ChatTheme(
    id: 'oldmoney',
    name: 'Old Money',
    emoji: '🎩',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFF4F1EA), Color(0xFFE8EEF5)],
    dark: [Color(0xFF0F1624), Color(0xFF1A2236)],
    bubble: [Color(0xFF1F3A5F), Color(0xFF6B5B3E)],
    pattern: ['🎩', '🥂', '⛵', '🐎', '🏛️'],
    burst: ['🥂', '✨', '🎩'],
  ),
  ChatTheme(
    id: 'cleangirl',
    name: 'Clean Girl',
    emoji: '🧴',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFFAF7F2), Color(0xFFF3EDE4)],
    dark: [Color(0xFF1A1815), Color(0xFF24211C)],
    bubble: [Color(0xFFA68A64), Color(0xFF8C7355)],
    pattern: ['🧴', '🤍', '✨', '🕊️', '🍵'],
    burst: ['🤍', '✨', '🕊️'],
  ),
  ChatTheme(
    id: 'vaporwave',
    name: 'Vaporwave',
    emoji: '🗿',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFFDE7F7), Color(0xFFE0F7FA)],
    dark: [Color(0xFF1A0B2E), Color(0xFF0B2A3A)],
    bubble: [Color(0xFFD81B90), Color(0xFF00ACC1)],
    pattern: ['🗿', '🌴', '💾', '🌅', '📼'],
    burst: ['🌴', '💾', '✨'],
  ),
  ChatTheme(
    id: 'synthwave',
    name: 'Synthwave',
    emoji: '🌅',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFF3E5F5), Color(0xFFFFE0EC)],
    dark: [Color(0xFF140A2E), Color(0xFF2A0B3F)],
    bubble: [Color(0xFFE91E8C), Color(0xFF5E35B1)],
    pattern: ['🌅', '🚗', '🎹', '⚡', '🌴'],
    burst: ['⚡', '🌅', '✨'],
  ),
  ChatTheme(
    id: 'frutiger',
    name: 'Frutiger Aero',
    emoji: '💧',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFE1F5FE), Color(0xFFE8F5E9)],
    dark: [Color(0xFF062235), Color(0xFF0B3A2A)],
    bubble: [Color(0xFF0288D1), Color(0xFF43A047)],
    pattern: ['💧', '🌿', '🐠', '☁️', '✨'],
    burst: ['💧', '🌿', '☁️'],
  ),
  ChatTheme(
    id: 'glass',
    name: 'Liquid Glass',
    emoji: '🔮',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFEAF2FF), Color(0xFFF3E8FF)],
    dark: [Color(0xFF0E1426), Color(0xFF1A1236)],
    bubble: [Color(0xFF4F7DF3), Color(0xFF8B5CF6)],
    pattern: ['🔮', '💎', '💧', '✨', '🌐'],
    burst: ['💎', '✨', '💧'],
  ),
  ChatTheme(
    id: 'retrofuture',
    name: 'Retro Future',
    emoji: '🛸',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFE8EAF6), Color(0xFFFFF3E0)],
    dark: [Color(0xFF0D1330), Color(0xFF25143A)],
    bubble: [Color(0xFF3949AB), Color(0xFFF4511E)],
    pattern: ['🛸', '🚀', '👽', '⭐', '🔭'],
    burst: ['🛸', '⭐', '🚀'],
  ),
  ChatTheme(
    id: 'solarpunk',
    name: 'Solarpunk',
    emoji: '🌻',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFF1F8E9), Color(0xFFFFFDE7)],
    dark: [Color(0xFF0E2214), Color(0xFF1F2A0A)],
    bubble: [Color(0xFF2E8B57), Color(0xFFF57C00)],
    pattern: ['🌻', '🌿', '☀️', '🔋', '🌱'],
    burst: ['🌻', '🌱', '☀️'],
  ),
  ChatTheme(
    id: 'kawaii',
    name: 'Kawaii',
    emoji: '🍓',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFFFF0F7), Color(0xFFF3E8FF)],
    dark: [Color(0xFF2A1428), Color(0xFF2A1A3A)],
    bubble: [Color(0xFFF06292), Color(0xFFBA68C8)],
    pattern: ['🍓', '🌸', '⭐', '🐰', '🍡'],
    burst: ['🍓', '🌸', '⭐'],
  ),
  ChatTheme(
    id: 'mermaid',
    name: 'Mermaid',
    emoji: '🐚',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFE0F7FA), Color(0xFFF3E5F5)],
    dark: [Color(0xFF062A33), Color(0xFF1D1340)],
    bubble: [Color(0xFF00ACC1), Color(0xFF8E24AA)],
    pattern: ['🐚', '🌊', '✨', '🐠', '💎'],
    burst: ['🐚', '✨', '💎'],
  ),
  ChatTheme(
    id: 'balletcore',
    name: 'Balletcore',
    emoji: '🩰',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFFFF1F5), Color(0xFFF8F4F6)],
    dark: [Color(0xFF2B1822), Color(0xFF382230)],
    bubble: [Color(0xFFD4788F), Color(0xFFB05D75)],
    pattern: ['🩰', '🎀', '🌸', '🤍', '✨'],
    burst: ['🎀', '🌸', '✨'],
  ),
  ChatTheme(
    id: 'grunge',
    name: 'Grunge',
    emoji: '🖤',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFE0E0E0), Color(0xFFECEFF1)],
    dark: [Color(0xFF0B0B0D), Color(0xFF1A1A1E)],
    bubble: [Color(0xFF424242), Color(0xFF6A1B9A)],
    pattern: ['🖤', '⛓️', '🎸', '💀', '⚡'],
    burst: ['🖤', '⚡', '🎸'],
  ),
  ChatTheme(
    id: 'arcade',
    name: 'Retro Arcade',
    emoji: '🕹️',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFE8EAF6), Color(0xFFFFF3E0)],
    dark: [Color(0xFF0A0A1F), Color(0xFF1A0A2E)],
    bubble: [Color(0xFF3F51B5), Color(0xFFE91E63)],
    pattern: ['🕹️', '👾', '🍒', '⭐', '💎'],
    burst: ['👾', '⭐', '🍒'],
  ),
  ChatTheme(
    id: 'boba',
    name: 'Boba',
    emoji: '🥤',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFFFF3E0), Color(0xFFFCE4EC)],
    dark: [Color(0xFF2A1A12), Color(0xFF2E1A24)],
    bubble: [Color(0xFF8D6E63), Color(0xFFEC6A9B)],
    pattern: ['🥤', '🍓', '🧊', '🍡', '🍑'],
    burst: ['🥤', '🍓', '🧊'],
  ),
  ChatTheme(
    id: 'lavender',
    name: 'Lavender',
    emoji: '💜',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFF3E8FF), Color(0xFFEDE7F6)],
    dark: [Color(0xFF1D1230), Color(0xFF2A1C44)],
    bubble: [Color(0xFF7E57C2), Color(0xFF9C6ADE)],
    pattern: ['💜', '🌷', '🦋', '✨', '🌸'],
    burst: ['💜', '🦋', '✨'],
  ),
  ChatTheme(
    id: 'peach',
    name: 'Peach',
    emoji: '🍑',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFFFF0E6), Color(0xFFFFE4D6)],
    dark: [Color(0xFF2B1710), Color(0xFF3A1F15)],
    bubble: [Color(0xFFF4743B), Color(0xFFE5566D)],
    pattern: ['🍑', '🧡', '🌸', '☀️', '🍯'],
    burst: ['🍑', '🌸', '✨'],
  ),
  ChatTheme(
    id: 'rosegold',
    name: 'Rose Gold',
    emoji: '✨',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFFFF0EE), Color(0xFFF9E1DE)],
    dark: [Color(0xFF2A1A1A), Color(0xFF3A2424)],
    bubble: [Color(0xFFB76E79), Color(0xFFC27C7C)],
    pattern: ['✨', '💗', '🎀', '💎', '🌹'],
    burst: ['✨', '💎', '💗'],
  ),
  ChatTheme(
    id: 'noir',
    name: 'Midnight Noir',
    emoji: '🌑',
    category: 'Aesthetics',
    fresh: true,
    light: [Color(0xFFE8E8EE), Color(0xFFF0EEE8)],
    dark: [Color(0xFF07070C), Color(0xFF12121A)],
    bubble: [Color(0xFF2B2B3A), Color(0xFF8A6D1F)],
    pattern: ['🌑', '✨', '🥂', '🖤', '⭐'],
    burst: ['✨', '⭐', '🥂'],
  ),
  ChatTheme(
    id: 'basketball',
    name: 'Basketball',
    emoji: '🏀',
    category: 'Sports',
    light: [Color(0xFFFFF3E0), Color(0xFFECEFF1)],
    dark: [Color(0xFF1F1208), Color(0xFF14161C)],
    bubble: [Color(0xFFE65100), Color(0xFF37474F)],
    pattern: ['🏀', '🏆', '🔥', '👟', '⭐'],
    burst: ['🏀', '🏆', '🔥'],
  ),
  ChatTheme(
    id: 'volleyball',
    name: 'Volleyball',
    emoji: '🏐',
    category: 'Sports',
    light: [Color(0xFFE3F2FD), Color(0xFFFFF8E1)],
    dark: [Color(0xFF081A33), Color(0xFF2A220A)],
    bubble: [Color(0xFF1565C0), Color(0xFFEF8A00)],
    pattern: ['🏐', '🏆', '☀️', '🏖️', '⭐'],
    burst: ['🏐', '🏆', '⭐'],
  ),
  ChatTheme(
    id: 'wintergames',
    name: 'Winter Games',
    emoji: '⛷️',
    category: 'Sports',
    fresh: true,
    light: [Color(0xFFE3F2FD), Color(0xFFF5FAFF)],
    dark: [Color(0xFF081A2E), Color(0xFF10263F)],
    bubble: [Color(0xFF1E88E5), Color(0xFF5C6BC0)],
    pattern: ['⛷️', '🏂', '⛸️', '🥇', '❄️'],
    burst: ['❄️', '🥇', '⛷️'],
  ),
  ChatTheme(
    id: 'racing',
    name: 'Race Day',
    emoji: '🏁',
    category: 'Sports',
    light: [Color(0xFFECEFF1), Color(0xFFFFEBEE)],
    dark: [Color(0xFF0C0C10), Color(0xFF1F0A0A)],
    bubble: [Color(0xFF37474F), Color(0xFFD32F2F)],
    pattern: ['🏁', '🏎️', '⚡', '🔥', '🏆'],
    burst: ['🏁', '⚡', '🔥'],
  ),
  ChatTheme(
    id: 'gym',
    name: 'Gym Mode',
    emoji: '💪',
    category: 'Sports',
    light: [Color(0xFFFFF3E0), Color(0xFFECEFF1)],
    dark: [Color(0xFF0E1014), Color(0xFF1F1409)],
    bubble: [Color(0xFF455A64), Color(0xFFE65100)],
    pattern: ['💪', '🏋️', '🔥', '🥤', '🏆'],
    burst: ['💪', '🔥', '🏆'],
  ),
  ChatTheme(
    id: 'badminton',
    name: 'Badminton',
    emoji: '🏸',
    category: 'Sports',
    light: [Color(0xFFE8F5E9), Color(0xFFE3F2FD)],
    dark: [Color(0xFF08200F), Color(0xFF0A1F33)],
    bubble: [Color(0xFF2E7D32), Color(0xFF1976D2)],
    pattern: ['🏸', '🏆', '⭐', '👟', '💪'],
    burst: ['🏸', '🏆', '⭐'],
  ),
  ChatTheme(
    id: 'pizza',
    name: 'Pizza Night',
    emoji: '🍕',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF3E0), Color(0xFFFFEBEE)],
    dark: [Color(0xFF2A1408), Color(0xFF2E0F0F)],
    bubble: [Color(0xFFD84315), Color(0xFFB71C1C)],
    pattern: ['🍕', '🧀', '🍅', '🌿', '🔥'],
    burst: ['🍕', '🧀', '🍅'],
  ),
  ChatTheme(
    id: 'burger',
    name: 'Burger',
    emoji: '🍔',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF8E1), Color(0xFFFFEBEE)],
    dark: [Color(0xFF2A1D08), Color(0xFF2E1410)],
    bubble: [Color(0xFFE65100), Color(0xFFBF360C)],
    pattern: ['🍔', '🍟', '🥤', '🍅', '🧀'],
    burst: ['🍔', '🍟', '🥤'],
  ),
  ChatTheme(
    id: 'sushi',
    name: 'Sushi',
    emoji: '🍣',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF0F0), Color(0xFFE8F5E9)],
    dark: [Color(0xFF1A1014), Color(0xFF0F2016)],
    bubble: [Color(0xFFD84343), Color(0xFF2E7D5B)],
    pattern: ['🍣', '🍱', '🥢', '🍙', '🍵'],
    burst: ['🍣', '🍙', '🍱'],
  ),
  ChatTheme(
    id: 'ramen',
    name: 'Ramen',
    emoji: '🍜',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF8E1), Color(0xFFFFEBE0)],
    dark: [Color(0xFF2A1A0C), Color(0xFF2A130F)],
    bubble: [Color(0xFFC96A12), Color(0xFFA3392B)],
    pattern: ['🍜', '🥚', '🍥', '🔥', '🥢'],
    burst: ['🍜', '🍥', '🔥'],
  ),
  ChatTheme(
    id: 'icecream',
    name: 'Ice Cream',
    emoji: '🍦',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF0F7), Color(0xFFE3F2FD)],
    dark: [Color(0xFF2A1628), Color(0xFF102236)],
    bubble: [Color(0xFFEC6A9B), Color(0xFF4F8FE0)],
    pattern: ['🍦', '🍨', '🍧', '🍒', '🍭'],
    burst: ['🍦', '🍨', '🍒'],
  ),
  ChatTheme(
    id: 'halohalo',
    name: 'Halo-Halo',
    emoji: '🍧',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF0F7), Color(0xFFF3E8FF)],
    dark: [Color(0xFF2A1530), Color(0xFF201A3A)],
    bubble: [Color(0xFFD45BA8), Color(0xFF8E5CC8)],
    pattern: ['🍧', '🍨', '🍒', '🥥', '🍮'],
    burst: ['🍧', '🍒', '🥥'],
  ),
  ChatTheme(
    id: 'streetfood',
    name: 'Street Food',
    emoji: '🍢',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF3E0), Color(0xFFFFEBEE)],
    dark: [Color(0xFF2A1608), Color(0xFF2A100F)],
    bubble: [Color(0xFFE65100), Color(0xFFC62828)],
    pattern: ['🍢', '🌽', '🍌', '🥤', '🔥'],
    burst: ['🍢', '🌽', '🔥'],
  ),
  ChatTheme(
    id: 'mango',
    name: 'Mango Season',
    emoji: '🥭',
    category: 'Food & Drinks',
    light: [Color(0xFFFFF8E1), Color(0xFFFFF3C4)],
    dark: [Color(0xFF2A2008), Color(0xFF2A1A06)],
    bubble: [Color(0xFFE88A00), Color(0xFF2E7D32)],
    pattern: ['🥭', '🍃', '☀️', '🍍', '🍋'],
    burst: ['🥭', '🍃', '☀️'],
  ),
  ChatTheme(
    id: 'beach',
    name: 'Beach Day',
    emoji: '🏖️',
    category: 'Travel & Places',
    light: [Color(0xFFE0F7FA), Color(0xFFFFF8E1)],
    dark: [Color(0xFF04222B), Color(0xFF2A2208)],
    bubble: [Color(0xFF0097A7), Color(0xFFF57C00)],
    pattern: ['🏖️', '🌊', '🐚', '☀️', '🍹'],
    burst: ['🌊', '🐚', '☀️'],
  ),
  ChatTheme(
    id: 'tokyo',
    name: 'Tokyo Nights',
    emoji: '🗼',
    category: 'Travel & Places',
    light: [Color(0xFFF3E8FF), Color(0xFFFFE8F0)],
    dark: [Color(0xFF120A2A), Color(0xFF2A0B22)],
    bubble: [Color(0xFF7E57C2), Color(0xFFE91E63)],
    pattern: ['🗼', '🌸', '🍜', '🏮', '🚄'],
    burst: ['🌸', '🏮', '✨'],
  ),
  ChatTheme(
    id: 'paris',
    name: 'Paris',
    emoji: '🥐',
    category: 'Travel & Places',
    light: [Color(0xFFF5EEF8), Color(0xFFFFF0F0)],
    dark: [Color(0xFF1C1426), Color(0xFF2A1A22)],
    bubble: [Color(0xFF7E5A9E), Color(0xFFC26A7A)],
    pattern: ['🥐', '🥖', '🎨', '🌹', '☕'],
    burst: ['🥐', '🌹', '✨'],
  ),
  ChatTheme(
    id: 'citylights',
    name: 'City Lights',
    emoji: '🌃',
    category: 'Travel & Places',
    light: [Color(0xFFE8EAF6), Color(0xFFECEFF1)],
    dark: [Color(0xFF070B1A), Color(0xFF10162A)],
    bubble: [Color(0xFF3949AB), Color(0xFF00838F)],
    pattern: ['🌃', '🏙️', '🚕', '🌉', '✨'],
    burst: ['🌃', '✨', '🚕'],
  ),
  ChatTheme(
    id: 'camping',
    name: 'Camping',
    emoji: '🏕️',
    category: 'Travel & Places',
    light: [Color(0xFFE8F5E9), Color(0xFFFFF3E0)],
    dark: [Color(0xFF0A1A12), Color(0xFF1F1608)],
    bubble: [Color(0xFF2E7D32), Color(0xFFE65100)],
    pattern: ['🏕️', '🔥', '🌲', '⭐', '🌙'],
    burst: ['🔥', '⭐', '🌲'],
  ),
  ChatTheme(
    id: 'roadtrip',
    name: 'Road Trip',
    emoji: '🚗',
    category: 'Travel & Places',
    light: [Color(0xFFFFF3E0), Color(0xFFE3F2FD)],
    dark: [Color(0xFF1F1408), Color(0xFF0A1830)],
    bubble: [Color(0xFFE65100), Color(0xFF1565C0)],
    pattern: ['🚗', '🛣️', '🗺️', '⛽', '🎶'],
    burst: ['🚗', '🗺️', '🎶'],
  ),
  ChatTheme(
    id: 'jeepney',
    name: 'Jeepney',
    emoji: '🚌',
    category: 'Travel & Places',
    light: [Color(0xFFFFF8E1), Color(0xFFFFEBEE)],
    dark: [Color(0xFF2A1D06), Color(0xFF2A0F0F)],
    bubble: [Color(0xFFEF6C00), Color(0xFFC62828)],
    pattern: ['🚌', '🌴', '☀️', '🎶', '⭐'],
    burst: ['🚌', '🌴', '🎶'],
  ),
  ChatTheme(
    id: 'deepspace',
    name: 'Deep Space',
    emoji: '🪐',
    category: 'Travel & Places',
    light: [Color(0xFFEDE7F6), Color(0xFFE3EAFD)],
    dark: [Color(0xFF05051A), Color(0xFF120A33)],
    bubble: [Color(0xFF4527A0), Color(0xFF1565C0)],
    pattern: ['🪐', '🌍', '🛸', '☄️', '⭐'],
    burst: ['🪐', '☄️', '⭐'],
  ),
  ChatTheme(
    id: 'bunny',
    name: 'Bunny',
    emoji: '🐰',
    category: 'Cute & Friends',
    light: [Color(0xFFFFF0F5), Color(0xFFF3E8FF)],
    dark: [Color(0xFF2A1624), Color(0xFF22183A)],
    bubble: [Color(0xFFEC6A9B), Color(0xFF9575CD)],
    pattern: ['🐰', '🥕', '🌸', '🌷', '💗'],
    burst: ['🐰', '🥕', '💗'],
  ),
  ChatTheme(
    id: 'teddy',
    name: 'Teddy',
    emoji: '🧸',
    category: 'Cute & Friends',
    light: [Color(0xFFFFF3E0), Color(0xFFFBE9E7)],
    dark: [Color(0xFF2A1A10), Color(0xFF2E1A18)],
    bubble: [Color(0xFFA1704F), Color(0xFF8D5A44)],
    pattern: ['🧸', '🍯', '🎀', '💛', '⭐'],
    burst: ['🧸', '💛', '⭐'],
  ),
  ChatTheme(
    id: 'panda',
    name: 'Panda',
    emoji: '🐼',
    category: 'Cute & Friends',
    light: [Color(0xFFF5F5F5), Color(0xFFE8F5E9)],
    dark: [Color(0xFF101214), Color(0xFF0F1A14)],
    bubble: [Color(0xFF455A64), Color(0xFF2E7D32)],
    pattern: ['🐼', '🎋', '🍃', '🤍', '⭐'],
    burst: ['🐼', '🎋', '🍃'],
  ),
  ChatTheme(
    id: 'dino',
    name: 'Dino',
    emoji: '🦖',
    category: 'Cute & Friends',
    light: [Color(0xFFE8F5E9), Color(0xFFF1F8E9)],
    dark: [Color(0xFF0A1F10), Color(0xFF13230A)],
    bubble: [Color(0xFF2E7D32), Color(0xFF689F38)],
    pattern: ['🦖', '🦕', '🌿', '🥚', '🌋'],
    burst: ['🦖', '🦕', '🌿'],
  ),
  ChatTheme(
    id: 'unicorn',
    name: 'Unicorn',
    emoji: '🦄',
    category: 'Cute & Friends',
    light: [Color(0xFFFFF0F7), Color(0xFFEDE7F6)],
    dark: [Color(0xFF2A1530), Color(0xFF1E1840)],
    bubble: [Color(0xFFD63AA0), Color(0xFF7C4DFF)],
    pattern: ['🦄', '🌈', '⭐', '💖', '✨'],
    burst: ['🦄', '🌈', '✨'],
  ),
  ChatTheme(
    id: 'froggy',
    name: 'Froggy',
    emoji: '🐸',
    category: 'Cute & Friends',
    light: [Color(0xFFE8F5E9), Color(0xFFF1F8E9)],
    dark: [Color(0xFF0A2012), Color(0xFF0F2A10)],
    bubble: [Color(0xFF43A047), Color(0xFF00897B)],
    pattern: ['🐸', '🍃', '💧', '🌿', '🍄'],
    burst: ['🐸', '💧', '🍃'],
  ),
  ChatTheme(
    id: 'duckling',
    name: 'Duckling',
    emoji: '🐥',
    category: 'Cute & Friends',
    light: [Color(0xFFFFFDE7), Color(0xFFE3F2FD)],
    dark: [Color(0xFF2A2508), Color(0xFF0A2030)],
    bubble: [Color(0xFFE69500), Color(0xFF1E88E5)],
    pattern: ['🐥', '🐤', '💛', '🛁', '🌼'],
    burst: ['🐥', '🐤', '💛'],
  ),
  ChatTheme(
    id: 'butterfly',
    name: 'Butterfly',
    emoji: '🦋',
    category: 'Cute & Friends',
    light: [Color(0xFFF3E8FF), Color(0xFFE0F7FA)],
    dark: [Color(0xFF1D1230), Color(0xFF06262E)],
    bubble: [Color(0xFF7E57C2), Color(0xFF00ACC1)],
    pattern: ['🦋', '🌸', '🌿', '✨', '💜'],
    burst: ['🦋', '🌸', '✨'],
  ),
  ChatTheme(
    id: 'bee',
    name: 'Honey Bee',
    emoji: '🐝',
    category: 'Cute & Friends',
    light: [Color(0xFFFFF8E1), Color(0xFFFFF3C4)],
    dark: [Color(0xFF2A2008), Color(0xFF261A06)],
    bubble: [Color(0xFFEF8A00), Color(0xFF6D4C41)],
    pattern: ['🐝', '🍯', '🌼', '🌻', '🐞'],
    burst: ['🐝', '🍯', '🌼'],
  ),
  ChatTheme(
    id: 'hiphop',
    name: 'Hip Hop',
    emoji: '🎧',
    category: 'Music & Vibes',
    light: [Color(0xFFECEFF1), Color(0xFFFFF3E0)],
    dark: [Color(0xFF0C0C10), Color(0xFF1F1408)],
    bubble: [Color(0xFF37474F), Color(0xFFEF6C00)],
    pattern: ['🎧', '🎤', '🔥', '💎', '👑'],
    burst: ['🎤', '🔥', '👑'],
  ),
  ChatTheme(
    id: 'rock',
    name: 'Rock',
    emoji: '🎸',
    category: 'Music & Vibes',
    light: [Color(0xFFECEFF1), Color(0xFFFFEBEE)],
    dark: [Color(0xFF0C0C10), Color(0xFF1F0A0F)],
    bubble: [Color(0xFF455A64), Color(0xFFC62828)],
    pattern: ['🎸', '🤘', '⚡', '🔥', '🥁'],
    burst: ['🎸', '⚡', '🔥'],
  ),
  ChatTheme(
    id: 'jazz',
    name: 'Jazz Night',
    emoji: '🎷',
    category: 'Music & Vibes',
    light: [Color(0xFFEDE7F6), Color(0xFFFFF8E1)],
    dark: [Color(0xFF0A0A1F), Color(0xFF1A1405)],
    bubble: [Color(0xFF4527A0), Color(0xFFB8860B)],
    pattern: ['🎷', '🎹', '🎶', '🌙', '🥂'],
    burst: ['🎷', '🎶', '🌙'],
  ),
  ChatTheme(
    id: 'disco',
    name: 'Disco',
    emoji: '🕺',
    category: 'Music & Vibes',
    light: [Color(0xFFF3E5F5), Color(0xFFFFF8E1)],
    dark: [Color(0xFF1A0A2E), Color(0xFF2A0A33)],
    bubble: [Color(0xFF9C27B0), Color(0xFFE91E63)],
    pattern: ['🕺', '💃', '🎶', '✨', '🔮'],
    burst: ['🕺', '💃', '✨'],
  ),
];

ChatTheme chatThemeById(String id) =>
    kChatThemes.firstWhere((t) => t.id == id, orElse: () => kChatThemes.first);

/// Gradient background with a faint emoji pattern.
class ChatBackground extends StatelessWidget {
  final ChatTheme theme;
  const ChatBackground({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark changes
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.background,
          ),
        ),
        child: CustomPaint(
          size: Size.infinite,
          painter: _PatternPainter(theme.pattern,
              (AppColors.dark ? 0.10 : 0.18) * theme.patternStrength),
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  final List<String> emojis;
  final double opacity;
  _PatternPainter(this.emojis, this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    if (emojis.isEmpty) return;
    const cell = 78.0;
    final painters = [
      for (final e in emojis)
        TextPainter(
          text: TextSpan(text: e, style: const TextStyle(fontSize: 26)),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    canvas.saveLayer(
        Offset.zero & size, Paint()..color = Colors.white.withOpacity(opacity));
    final rows = (size.height / cell).ceil() + 1;
    final cols = (size.width / cell).ceil() + 1;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final tp = painters[(r * 3 + c * 2) % painters.length];
        final dx = c * cell + (r.isOdd ? cell / 2 : 0) + 20;
        final dy = r * cell + 20;
        canvas.save();
        canvas.translate(dx, dy);
        canvas.rotate((r + c).isEven ? -0.25 : 0.25);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PatternPainter old) =>
      old.opacity != opacity || old.emojis != emojis;
}

class _Particle {
  final double x;
  final double delay;
  final double speed;
  final double sway;
  final double phase;
  final TextPainter tp;
  _Particle(this.x, this.delay, this.speed, this.sway, this.phase, this.tp);
}

/// Emojis fall from the top for a few seconds (confetti, snow, hearts...).
class ParticleBurst extends StatefulWidget {
  final List<String> emojis;
  final VoidCallback? onDone;
  const ParticleBurst({super.key, required this.emojis, this.onDone});

  @override
  State<ParticleBurst> createState() => _ParticleBurstState();
}

class _ParticleBurstState extends State<ParticleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Particle> _ps;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _ps = List.generate(32, (i) {
      final tp = TextPainter(
        text: TextSpan(
          text: widget.emojis[i % widget.emojis.length],
          style: TextStyle(fontSize: 20 + rng.nextDouble() * 18),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      return _Particle(
        rng.nextDouble(),
        rng.nextDouble() * 0.4,
        1.0 + rng.nextDouble() * 0.6,
        1 + rng.nextDouble() * 2,
        rng.nextDouble() * 6.28,
        tp,
      );
    });
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 4500))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone?.call();
      })
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _BurstPainter(_ps, _c.value),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final List<_Particle> ps;
  final double value;
  _BurstPainter(this.ps, this.value);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in ps) {
      final t = ((value - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final progress = t * p.speed;
      if (progress >= 1) continue;
      final y = -40 + progress * (size.height + 80);
      final x = p.x * size.width + sin(progress * 6.28 * p.sway + p.phase) * 22;
      p.tp.paint(canvas, Offset(x, y));
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.value != value;
}
