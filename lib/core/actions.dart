import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/call_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/live_call_screen.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';
import '../services/db_service.dart';
import '../services/rtc_call.dart';
import 'theme.dart';

void openChatWithUser(BuildContext context, AppUser user) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(
        chatId: Db.directId(Db.me, user.uid),
        isGroup: false,
        peerId: user.uid,
      ),
    ),
  );
}

void openChatFromSummary(BuildContext context, ChatSummary s) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(
        chatId: s.chatId,
        isGroup: s.isGroup,
        peerId: s.peerId,
        groupName: s.groupName,
      ),
    ),
  );
}

/// Real one-to-one voice / video call (WebRTC).
void startCall(BuildContext context, AppUser peer, {required bool video}) {
  if (RtcCall.active || RtcCall.ringing) {
    showToast(context, 'You are already in a call.');
    return;
  }
  final callId = Db.ref('calls').push().key!;
  Navigator.push(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => LiveCallScreen(
        callId: callId,
        peerId: peer.uid,
        peerName: peer.name,
        peerPhoto: peer.photoUrl,
        video: video,
        isCaller: true,
      ),
    ),
  );
}

/// Voice or video call with everyone in a group chat.
Future<void> startGroupCall(BuildContext context,
    {required String chatId,
    required String groupName,
    required bool video}) async {
  final members = await Db.groupMembers(chatId);
  if (!context.mounted) return;
  if (members.length < 2) {
    showToast(context, 'There is nobody to call in this group.');
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => CallScreen(
        peerId: 'group:$chatId',
        peerName: groupName,
        peerPhoto: '',
        video: video,
        isCaller: true,
        groupMembers: members,
      ),
    ),
  );
}

Future<void> confirmLogout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Log out'),
      content: const Text('Are you sure you want to log out of J&J Messenger?'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel')),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Log out',
                style: TextStyle(color: AppColors.danger))),
      ],
    ),
  );
  if (ok == true) {
    try {
      await AuthService.logout();
    } catch (e) {
      if (context.mounted) showToast(context, AuthService.friendlyError(e));
    }
  }
}
