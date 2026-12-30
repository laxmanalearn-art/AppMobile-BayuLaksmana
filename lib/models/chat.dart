/// [Materi 10] Model untuk fitur chat.
///
/// Status pesan milik kita (seperti WhatsApp):
///   sending   🕓  sedang dikirim (belum sampai server)
///   failed    ⚠️  gagal dikirim (ketuk untuk kirim ulang)
///   sent      ✓   tersimpan di server
///   delivered ✓✓  sudah sampai di HP penerima
///   read      ✓✓ (biru) sudah dibaca penerima
enum MessageStatus { sending, failed, sent, delivered, read }

/// User yang bisa diajak chat (dari GET /api/me/contacts).
class ChatUser {
  final int id;
  final String? name;
  final String email;
  final String? nim;
  final String? prodi;
  final String role;
  final String? photoUrl;

  const ChatUser({
    required this.id,
    this.name,
    required this.email,
    this.nim,
    this.prodi,
    this.role = 'mahasiswa',
    this.photoUrl,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) => ChatUser(
        id: json['id'] as int,
        name: json['name'] as String?,
        email: json['email'] as String,
        nim: json['nim'] as String?,
        prodi: json['prodi'] as String?,
        role: json['role'] as String? ?? 'mahasiswa',
        photoUrl: json['photo_url'] as String?,
      );

  String get displayName => name ?? email;
}

/// Satu pesan.
class ChatMessage {
  /// null jika pesan masih dikirim (belum punya id dari server)
  final int? id;
  final int conversationId;
  final int senderId;
  final String? senderName;
  final String body;

  /// ID buatan aplikasi → mencegah pesan dobel saat dikirim ulang
  final String? clientId;
  final DateTime createdAt;
  final bool isMine;

  /// Hanya untuk pesan yang sedang/gagal dikirim (status lain dihitung dari server)
  final MessageStatus? localStatus;

  const ChatMessage({
    this.id,
    required this.conversationId,
    required this.senderId,
    this.senderName,
    required this.body,
    this.clientId,
    required this.createdAt,
    required this.isMine,
    this.localStatus,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as int,
        conversationId: json['conversation_id'] as int,
        senderId: json['sender_id'] as int,
        senderName: json['sender_name'] as String?,
        body: json['body'] as String,
        clientId: json['client_id'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        isMine: json['is_mine'] as bool? ?? false,
      );

  /// Pesan sementara yang ditampilkan SEBELUM server menjawab ("optimistic UI").
  factory ChatMessage.pending({
    required int conversationId,
    required String body,
    required String clientId,
  }) =>
      ChatMessage(
        conversationId: conversationId,
        senderId: 0,
        body: body,
        clientId: clientId,
        createdAt: DateTime.now(),
        isMine: true,
        localStatus: MessageStatus.sending,
      );

  ChatMessage copyWith({MessageStatus? localStatus}) => ChatMessage(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        senderName: senderName,
        body: body,
        clientId: clientId,
        createdAt: createdAt,
        isMine: isMine,
        localStatus: localStatus,
      );

  /// Hitung status centang dari "progres" lawan bicara yang dikirim server:
  ///   deliveredUpTo = id pesan terakhir yang sudah SAMPAI di HP lawan
  ///   readUpTo      = id pesan terakhir yang sudah DIBACA lawan
  MessageStatus statusWith({required int deliveredUpTo, required int readUpTo}) {
    if (localStatus != null) return localStatus!;
    if (id == null) return MessageStatus.sending;
    if (readUpTo >= id!) return MessageStatus.read;
    if (deliveredUpTo >= id!) return MessageStatus.delivered;
    return MessageStatus.sent;
  }
}

/// Tingkatan badge chat streak (Teman, Sahabat, Sahabat Super, Someone Special).
class StreakBadge {
  final int level;
  final String key;
  final String? title;
  final int minDays;
  final String colorHex;
  final String description;
  final int? daysRemaining;

  const StreakBadge({
    required this.level,
    required this.key,
    this.title,
    required this.minDays,
    required this.colorHex,
    this.description = '',
    this.daysRemaining,
  });

  factory StreakBadge.fromJson(Map<String, dynamic> json) => StreakBadge(
        level: json['level'] as int? ?? 0,
        key: json['key'] as String? ?? 'none',
        title: json['title'] as String?,
        minDays: json['min_days'] as int? ?? 0,
        colorHex: json['color'] as String? ?? '#9E9E9E',
        description: json['description'] as String? ?? '',
        daysRemaining: json['days_remaining'] as int?,
      );

  bool get isUnlocked => level > 0 && title != null;

  static const List<StreakBadge> defaultTiers = [
    StreakBadge(
      level: 1,
      key: 'teman',
      title: 'Teman',
      minDays: 3,
      colorHex: '#FB8C00',
      description: 'Ngobrol bareng 3 hari berturut-turut',
    ),
    StreakBadge(
      level: 2,
      key: 'sahabat',
      title: 'Sahabat',
      minDays: 7,
      colorHex: '#F4511E',
      description: 'Kompak seminggu penuh tanpa putus',
    ),
    StreakBadge(
      level: 3,
      key: 'sahabat_super',
      title: 'Sahabat Super',
      minDays: 14,
      colorHex: '#8E24AA',
      description: '2 minggu nonstop selalu saling sapa',
    ),
    StreakBadge(
      level: 4,
      key: 'someone_special',
      title: 'Someone Special',
      minDays: 30,
      colorHex: '#E91E63',
      description: 'Sebulan penuh tak terpisahkan!',
    ),
  ];

  static const StreakBadge none = StreakBadge(
    level: 0,
    key: 'none',
    title: null,
    minDays: 0,
    colorHex: '#9E9E9E',
    description: 'Chat setiap hari untuk mulai membuka badge',
  );
}

/// State chat streak harian untuk satu percakapan private.
class ChatStreak {
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActiveDate;
  final bool isActiveToday;
  final bool isAtRisk;
  final bool mySentToday;
  final bool peerSentToday;
  final String status; // active, waiting_peer, waiting_me, at_risk, broken, inactive
  final StreakBadge badge;
  final StreakBadge? nextBadge;
  final bool streakIncremented;
  final bool badgeUpgraded;

  const ChatStreak({
    required this.currentStreak,
    required this.longestStreak,
    this.lastActiveDate,
    required this.isActiveToday,
    required this.isAtRisk,
    required this.mySentToday,
    required this.peerSentToday,
    required this.status,
    required this.badge,
    this.nextBadge,
    this.streakIncremented = false,
    this.badgeUpgraded = false,
  });

  factory ChatStreak.fromJson(Map<String, dynamic> json) => ChatStreak(
        currentStreak: json['current_streak'] as int? ?? 0,
        longestStreak: json['longest_streak'] as int? ?? 0,
        lastActiveDate: json['last_active_date'] == null
            ? null
            : DateTime.tryParse(json['last_active_date'] as String),
        isActiveToday: json['is_active_today'] as bool? ?? false,
        isAtRisk: json['is_at_risk'] as bool? ?? false,
        mySentToday: json['my_sent_today'] as bool? ?? false,
        peerSentToday: json['peer_sent_today'] as bool? ?? false,
        status: json['status'] as String? ?? 'inactive',
        badge: json['badge'] is Map<String, dynamic>
            ? StreakBadge.fromJson(json['badge'] as Map<String, dynamic>)
            : StreakBadge.none,
        nextBadge: json['next_badge'] is Map<String, dynamic>
            ? StreakBadge.fromJson(json['next_badge'] as Map<String, dynamic>)
            : null,
        streakIncremented: json['streak_incremented'] as bool? ?? false,
        badgeUpgraded: json['badge_upgraded'] as bool? ?? false,
      );

  /// Tampil di daftar chat jika streak sudah berjalan atau salah satu sudah menyapa hari ini.
  bool get shouldShowInList =>
      currentStreak > 0 || mySentToday || peerSentToday;

  /// Progres menuju badge berikutnya (0.0 .. 1.0).
  double get progressToNext {
    final next = nextBadge;
    if (next == null) return 1.0;
    final start = badge.minDays;
    final span = next.minDays - start;
    if (span <= 0) return 1.0;
    return ((currentStreak - start) / span).clamp(0.0, 1.0);
  }
}

/// Detail streak dari GET /api/me/chats/{id}/streak.
class ChatStreakDetail {
  final ChatStreak streak;
  final List<StreakBadge> tiers;

  const ChatStreakDetail({required this.streak, required this.tiers});
}

/// Item streak per teman pada GET /api/me/streaks.
class StreakSummaryItem {
  final int conversationId;
  final ChatUser peer;
  final ChatStreak streak;

  const StreakSummaryItem({
    required this.conversationId,
    required this.peer,
    required this.streak,
  });

  factory StreakSummaryItem.fromJson(Map<String, dynamic> json) =>
      StreakSummaryItem(
        conversationId: json['conversation_id'] as int,
        peer: ChatUser.fromJson(json['peer'] as Map<String, dynamic>),
        streak: ChatStreak.fromJson(json['streak'] as Map<String, dynamic>),
      );
}

/// Ringkasan seluruh streak milik user (GET /api/me/streaks).
class StreakSummary {
  final int activeCount;
  final int atRiskCount;
  final int bestStreak;
  final StreakBadge highestBadge;
  final List<StreakSummaryItem> items;
  final List<StreakBadge> tiers;

  const StreakSummary({
    required this.activeCount,
    required this.atRiskCount,
    required this.bestStreak,
    required this.highestBadge,
    required this.items,
    required this.tiers,
  });

  factory StreakSummary.fromJson(Map<String, dynamic> json) => StreakSummary(
        activeCount: json['active_count'] as int? ?? 0,
        atRiskCount: json['at_risk_count'] as int? ?? 0,
        bestStreak: json['best_streak'] as int? ?? 0,
        highestBadge: json['highest_badge'] is Map<String, dynamic>
            ? StreakBadge.fromJson(
                json['highest_badge'] as Map<String, dynamic>,
              )
            : StreakBadge.none,
        items: (json['items'] as List? ?? const [])
            .map(
              (item) =>
                  StreakSummaryItem.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
        tiers: (json['tiers'] as List? ?? const [])
            .map((t) => StreakBadge.fromJson(t as Map<String, dynamic>))
            .toList(),
      );
}

/// Hasil POST /api/me/chats/{id}/messages (beserta update streak bila private chat).
class SendMessageResult {
  final ChatMessage message;
  final ChatStreak? streak;

  const SendMessageResult({required this.message, this.streak});
}

/// Satu percakapan di daftar chat (GET /api/me/chats).
class Conversation {
  final int id;
  final String type; // "private" / "group"
  final String title;
  final ChatUser? peer; // lawan bicara (chat private)
  final ChatMessage? lastMessage;
  final int unreadCount;
  final int deliveredUpTo;
  final int readUpTo;
  final ChatStreak? streak;

  const Conversation({
    required this.id,
    required this.type,
    required this.title,
    this.peer,
    this.lastMessage,
    this.unreadCount = 0,
    this.deliveredUpTo = 0,
    this.readUpTo = 0,
    this.streak,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        id: json['id'] as int,
        type: json['type'] as String? ?? 'private',
        title: json['title'] as String? ?? 'Chat',
        peer: json['peer'] == null
            ? null
            : ChatUser.fromJson(json['peer'] as Map<String, dynamic>),
        lastMessage: json['last_message'] == null
            ? null
            : ChatMessage.fromJson(json['last_message'] as Map<String, dynamic>),
        unreadCount: json['unread_count'] as int? ?? 0,
        deliveredUpTo: json['delivered_up_to'] as int? ?? 0,
        readUpTo: json['read_up_to'] as int? ?? 0,
        streak: json['streak'] is Map<String, dynamic>
            ? ChatStreak.fromJson(json['streak'] as Map<String, dynamic>)
            : null,
      );

  /// Status centang pesan terakhir (hanya berarti jika pesan itu milik kita).
  MessageStatus? get lastMessageStatus => lastMessage?.isMine == true
      ? lastMessage!.statusWith(deliveredUpTo: deliveredUpTo, readUpTo: readUpTo)
      : null;
}

/// Hasil GET /api/me/chats
class ChatList {
  final List<Conversation> items;
  final int totalUnread;

  const ChatList({required this.items, required this.totalUnread});
}

/// Hasil GET /api/me/chats/{id}/messages
class MessagePage {
  final List<ChatMessage> messages;
  final int deliveredUpTo;
  final int readUpTo;
  final bool hasMore; // masih ada pesan yang lebih lama?

  const MessagePage({
    required this.messages,
    required this.deliveredUpTo,
    required this.readUpTo,
    required this.hasMore,
  });
}
