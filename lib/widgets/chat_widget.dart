import 'package:material_ui/material_ui.dart';

import 'package:soal2_profil_app/models/chat.dart';
import 'package:soal2_profil_app/utils/chat_format.dart';

/// [Materi 10] Widget kecil yang dipakai beberapa halaman chat.

/// Palet warna chat adaptif untuk Light Mode & Dark Mode (kontras tinggi).
class ChatColors {
  ChatColors._();
  static const primary = Color(0xFF075E54); // hijau tua (AppBar light)
  static const primaryDark = Color(0xFF1F2C34); // abu tua (AppBar dark)
  static const accent = Color(0xFF00A884); // hijau terang (badge, tombol)
  static const background = Color(0xFFECE5DD); // latar ruang chat light
  static const backgroundDark = Color(0xFF0B141A); // latar ruang chat dark
  static const myBubble = Color(0xFFD9FDD3); // gelembung pesan kita light
  static const myBubbleDark = Color(0xFF005C4B); // gelembung pesan kita dark
  static const peerBubble = Color(0xFFFFFFFF); // gelembung lawan light
  static const peerBubbleDark = Color(0xFF202C33); // gelembung lawan dark
  static const readTick = Color(0xFF0097DB); // centang biru light
  static const readTickDark = Color(0xFF53BDEB); // centang biru dark

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color appBar(BuildContext context) =>
      isDark(context) ? primaryDark : primary;

  static Color chatBackground(BuildContext context) =>
      isDark(context) ? backgroundDark : background;

  static Color bubbleColor(BuildContext context, {required bool mine}) {
    final dark = isDark(context);
    if (mine) return dark ? myBubbleDark : myBubble;
    return dark ? peerBubbleDark : peerBubble;
  }

  static Color messageText(BuildContext context) =>
      isDark(context) ? const Color(0xFFE9EDEF) : const Color(0xFF111B21);

  static Color metaText(BuildContext context) =>
      isDark(context) ? const Color(0xFFAEBAC1) : const Color(0xFF54656F);

  static Color inputBg(BuildContext context) =>
      isDark(context) ? const Color(0xFF2A3942) : const Color(0xFFFFFFFF);

  static Color inputHint(BuildContext context) =>
      isDark(context) ? const Color(0xFF8696A0) : const Color(0xFF667781);

  static Color dateChipBg(BuildContext context) =>
      isDark(context) ? const Color(0xFF182229) : const Color(0xFFE1F2FB);

  static Color dateChipText(BuildContext context) =>
      isDark(context) ? const Color(0xFFD1D7DB) : const Color(0xFF1F2C34);

  static Color tickRead(BuildContext context) =>
      isDark(context) ? readTickDark : readTick;

  static Color tickNeutral(BuildContext context) =>
      isDark(context) ? const Color(0xFFAEBAC1) : const Color(0xFF667781);

  static Color errorText(BuildContext context) =>
      isDark(context) ? const Color(0xFFFF8A80) : const Color(0xFFD32F2F);
}

/// Avatar bulat berisi huruf pertama nama, warnanya tetap per user.
class ChatAvatar extends StatelessWidget {
  final String name;
  final int seed;
  final double radius;

  const ChatAvatar({
    super.key,
    required this.name,
    required this.seed,
    this.radius = 24,
  });

  static const _colors = [
    Colors.teal,
    Colors.indigo,
    Colors.orange,
    Colors.purple,
    Colors.blueGrey,
    Colors.pink,
    Colors.green,
    Colors.brown,
  ];

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: _colors[seed % _colors.length],
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(color: Colors.white, fontSize: radius * 0.8),
      ),
    );
  }
}

/// Ikon centang sesuai status pesan.
class StatusTick extends StatelessWidget {
  final MessageStatus status;
  final double size;

  const StatusTick({super.key, required this.status, this.size = 16});

  @override
  Widget build(BuildContext context) {
    final neutral = ChatColors.tickNeutral(context);
    final errColor = ChatColors.errorText(context);
    return switch (status) {
      MessageStatus.sending => Icon(
        Icons.access_time,
        size: size - 2,
        color: neutral,
      ),
      MessageStatus.failed => Icon(
        Icons.error_outline,
        size: size,
        color: errColor,
      ),
      MessageStatus.sent => Icon(Icons.done, size: size, color: neutral),
      MessageStatus.delivered => Icon(
        Icons.done_all,
        size: size,
        color: neutral,
      ),
      MessageStatus.read => Icon(
        Icons.done_all,
        size: size,
        color: ChatColors.tickRead(context),
      ),
    };
  }
}

/// Gelembung satu pesan. Adaptif Light Mode & Dark Mode dengan kontras tinggi.
class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final MessageStatus? status; // hanya untuk pesan kita
  final VoidCallback? onRetry; // diisi jika status gagal

  const MessageBubble({
    super.key,
    required this.message,
    this.status,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final dark = ChatColors.isDark(context);
    final textColor = ChatColors.messageText(context);
    final metaColor = ChatColors.metaText(context);
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.78,
      ),
      margin: EdgeInsets.only(
        top: 3,
        bottom: 3,
        left: mine ? 48 : 10,
        right: mine ? 10 : 48,
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 10, 5),
      decoration: BoxDecoration(
        color: ChatColors.bubbleColor(context, mine: mine),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(12),
          topRight: const Radius.circular(12),
          bottomLeft: Radius.circular(mine ? 12 : 2),
          bottomRight: Radius.circular(mine ? 2 : 12),
        ),
        boxShadow: [
          BoxShadow(
            color: dark ? Colors.black38 : Colors.black12,
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              message.body,
              style: TextStyle(
                fontSize: 15.5,
                height: 1.32,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatJam(message.createdAt),
                style: TextStyle(fontSize: 11, color: metaColor),
              ),
              if (mine && status != null) ...[
                const SizedBox(width: 4),
                StatusTick(status: status!),
              ],
            ],
          ),
          if (status == MessageStatus.failed)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Gagal terkirim. Ketuk untuk kirim ulang.',
                style: TextStyle(
                  fontSize: 11,
                  color: ChatColors.errorText(context),
                ),
              ),
            ),
        ],
      ),
    );

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: status == MessageStatus.failed
          ? GestureDetector(onTap: onRetry, child: bubble)
          : bubble,
    );
  }
}

/// Label tanggal di tengah ("Hari ini", "Kemarin", ...).
class DateChip extends StatelessWidget {
  final DateTime date;

  const DateChip({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: ChatColors.dateChipBg(context),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          formatLabelTanggal(date),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: ChatColors.dateChipText(context),
          ),
        ),
      ),
    );
  }
}
