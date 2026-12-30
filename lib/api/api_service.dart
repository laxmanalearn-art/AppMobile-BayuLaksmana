import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:soal2_profil_app/api/api_config.dart';
import 'package:soal2_profil_app/models/app_notification.dart';
import 'package:soal2_profil_app/models/user_profile.dart';
import 'package:soal2_profil_app/models/chat.dart';
import 'package:soal2_profil_app/models/run.dart';

/// Error dari API, berisi pesan yang siap ditampilkan ke user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Error per field dari server (status 422).
  final Map<String, String> fieldErrors;

  ApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  @override
  String toString() => message;
}

/// Semua komunikasi aplikasi dengan backend berada di sini.
/// Screen tidak memanggil HTTP secara langsung.
class ApiService {
  ApiService._();

  // ================================================================
  // BAGIAN 1 — HTTP CONFIGURATION & AUTHENTICATION
  // ================================================================

  /// Membuat header request dengan Firebase ID Token.
  static Future<Map<String, String>> _headers() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw ApiException('Anda belum login', statusCode: 401);
    }

    // Firebase otomatis memperbarui token jika diperlukan.
    final idToken = await user.getIdToken();

    return {
      'Authorization': 'Bearer $idToken',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  /// Mengirim request HTTP dan memproses JSON response.
  ///
  /// Mendukung GET, POST, PUT, PATCH, dan DELETE.
  /// Melempar ApiException jika terjadi kesalahan.
  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');

    final headers = await _headers();

    final encoded = body == null ? null : jsonEncode(body);

    http.Response response;

    try {
      final Future<http.Response> request = switch (method) {
        'GET' => http.get(url, headers: headers),
        'POST' => http.post(url, headers: headers, body: encoded),
        'PUT' => http.put(url, headers: headers, body: encoded),
        'PATCH' => http.patch(url, headers: headers, body: encoded),
        'DELETE' => http.delete(url, headers: headers, body: encoded),
        _ => throw ArgumentError('Method tidak dikenal: $method'),
      };

      response = await request.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Coba lagi nanti.');
    } on http.ClientException catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server '
        '(${ApiConfig.baseUrl}).\n${e.message}',
      );
    }

    debugPrint('[API] $method $path → ${response.statusCode}');

    Map<String, dynamic> json;

    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw ApiException(
        'Respons server bukan JSON '
        '(status ${response.statusCode})',
        statusCode: response.statusCode,
      );
    } on TypeError {
      throw ApiException(
        'Format respons server tidak valid',
        statusCode: response.statusCode,
      );
    }

    if (json['success'] != true) {
      final rawErrors = json['errors'];

      final errors = rawErrors is Map
          ? rawErrors.map(
              (key, value) => MapEntry(key.toString(), value.toString()),
            )
          : <String, String>{};

      throw ApiException(
        json['message']?.toString() ?? 'Terjadi kesalahan',
        statusCode: response.statusCode,
        fieldErrors: errors,
      );
    }

    return json;
  }

  // ================================================================
  // BAGIAN 2 — USER PROFILE
  // ================================================================

  /// POST /api/me/login
  /// Catat login dan ambil profil dari MySQL.
  static Future<UserProfile> login() async {
    final json = await _send('POST', '/me/login');

    return UserProfile.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// GET /api/me
  /// Mengambil profil user yang sedang login.
  static Future<UserProfile> getProfile() async {
    final json = await _send('GET', '/me');

    return UserProfile.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// PUT /api/me
  /// Memperbarui profil user.
  static Future<UserProfile> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) async {
    final json = await _send(
      'PUT',
      '/me',
      body: {
        'name': name,
        'nim': nim,
        'prodi': prodi,
        'angkatan': angkatan,
        'phone': phone,
      },
    );

    return UserProfile.fromJson(json['data'] as Map<String, dynamic>);
  }

  // ================================================================
  // BAGIAN 3 — FIREBASE CLOUD MESSAGING (FCM)
  // ================================================================

  /// POST /api/me/devices
  /// Mendaftarkan FCM token perangkat.
  static Future<void> registerDevice(String fcmToken) async {
    await _send(
      'POST',
      '/me/devices',
      body: {'fcm_token': fcmToken, 'platform': defaultTargetPlatform.name},
    );
  }

  /// DELETE /api/me/devices/{token}
  /// Menghapus registrasi perangkat saat logout.
  static Future<void> unregisterDevice(String fcmToken) async {
    await _send('DELETE', '/me/devices/${Uri.encodeComponent(fcmToken)}');
  }

  // ================================================================
  // BAGIAN 4 — NOTIFICATIONS
  // ================================================================

  /// GET /api/me/notifications
  /// Mengambil daftar notifikasi.
  static Future<NotificationPage> getNotifications({
    bool unreadOnly = false,
  }) async {
    final query = unreadOnly ? '?unread=1' : '';

    final json = await _send('GET', '/me/notifications$query');

    final list = (json['data'] as List)
        .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
        .toList();

    return NotificationPage(
      items: list,
      unreadCount: json['unread_count'] as int,
    );
  }

  /// PATCH /api/me/notifications/{id}/read
  /// Menandai satu notifikasi sudah dibaca.
  static Future<void> markAsRead(int notificationId) async {
    await _send('PATCH', '/me/notifications/$notificationId/read');
  }

  /// PATCH /api/me/notifications/read-all
  /// Menandai semua notifikasi sudah dibaca.
  static Future<void> markAllAsRead() async {
    await _send('PATCH', '/me/notifications/read-all');
  }

  // ================================================================
  // BAGIAN 5 — CHAT (MATERI 10)
  // ================================================================

  /// GET /api/me/contacts?search=
  /// Mengambil daftar user yang bisa diajak chat.
  static Future<List<ChatUser>> getContacts({String search = ''}) async {
    final query = search.isEmpty
        ? ''
        : '?search=${Uri.encodeQueryComponent(search)}';

    final json = await _send('GET', '/me/contacts$query');

    return (json['data'] as List)
        .map((item) => ChatUser.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// GET /api/me/chats
  /// Mengambil daftar percakapan dan total pesan belum dibaca.
  static Future<ChatList> getChats() async {
    final json = await _send('GET', '/me/chats');

    final items = (json['data'] as List)
        .map((item) => Conversation.fromJson(item as Map<String, dynamic>))
        .toList();

    return ChatList(
      items: items,
      totalUnread: json['total_unread'] as int? ?? 0,
    );
  }

  /// POST /api/me/chats
  /// Membuka percakapan dengan user lain.
  /// Percakapan dibuat jika belum tersedia.
  static Future<Conversation> openChat(int userId) async {
    final json = await _send('POST', '/me/chats', body: {'user_id': userId});
    return Conversation.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// GET /api/me/chats/{id}/messages
  ///
  /// afterId:
  /// Mengambil pesan baru setelah ID tertentu (polling).
  ///
  /// beforeId:
  /// Mengambil pesan lama sebelum ID tertentu (pagination).
  static Future<MessagePage> getMessages(
    int chatId, {
    int? afterId,
    int? beforeId,
  }) async {
    final params = <String>[
      if (afterId != null) 'after_id=$afterId',
      if (beforeId != null) 'before_id=$beforeId',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final json = await _send('GET', '/me/chats/$chatId/messages$query');
    return MessagePage(
      messages: (json['data'] as List)
          .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
          .toList(),
      deliveredUpTo: json['delivered_up_to'] as int? ?? 0,
      readUpTo: json['read_up_to'] as int? ?? 0,
      hasMore: json['has_more'] as bool? ?? false,
    );
  }

  /// POST /api/me/chats/{id}/messages
  /// Mengirim pesan sekaligus menerima pembaruan streak (bila chat private).
  ///
  /// clientId yang sama boleh dikirim ulang.
  /// Server diharapkan tidak membuat pesan duplikat.
  static Future<SendMessageResult> sendMessage(
    int chatId,
    String body,
    String clientId,
  ) async {
    final json = await _send(
      'POST',
      '/me/chats/$chatId/messages',
      body: {'body': body, 'client_id': clientId},
    );
    final rawStreak = json['streak'];
    return SendMessageResult(
      message: ChatMessage.fromJson(json['data'] as Map<String, dynamic>),
      streak: rawStreak is Map<String, dynamic>
          ? ChatStreak.fromJson(rawStreak)
          : null,
    );
  }

  /// PATCH /api/me/chats/{id}/read
  /// Menandai semua pesan dalam percakapan sudah dibaca.
  static Future<void> markChatRead(int chatId) async {
    await _send('PATCH', '/me/chats/$chatId/read');
  }

  /// GET /api/me/chats/{id}/streak
  /// Mengambil detail streak & daftar tingkatan badge untuk satu chat private.
  static Future<ChatStreakDetail> getChatStreak(int chatId) async {
    final json = await _send('GET', '/me/chats/$chatId/streak');
    final tiers = (json['tiers'] as List? ?? const [])
        .map((t) => StreakBadge.fromJson(t as Map<String, dynamic>))
        .toList();
    return ChatStreakDetail(
      streak: ChatStreak.fromJson(json['data'] as Map<String, dynamic>),
      tiers: tiers.isEmpty ? StreakBadge.defaultTiers : tiers,
    );
  }

  /// GET /api/me/streaks
  /// Mengambil ringkasan semua chat streak & badge tertinggi milik user.
  static Future<StreakSummary> getMyStreaks() async {
    final json = await _send('GET', '/me/streaks');
    return StreakSummary.fromJson(json['data'] as Map<String, dynamic>);
  }
  //  BAGIAN 4 — [Materi 12] Pelacak lari
  // ================================================================

  /// POST /api/me/runs — simpan satu lari (ringkasan + semua titik GPS).
  /// clientId yang sama boleh dikirim ulang: server tidak membuat data dobel.
  static Future<RunSummary> saveRun(NewRun run) async {
    final json = await _send('POST', '/me/runs', body: run.toJson());
    return RunSummary.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// GET /api/me/runs — riwayat lari saya + total.
  ///   beforeId → halaman berikutnya (lari yang lebih lama)
  static Future<RunHistoryPage> getRuns({int? beforeId, int limit = 20}) async {
    final query =
        '?limit=$limit${beforeId != null ? '&before_id=$beforeId' : ''}';
    final json = await _send('GET', '/me/runs$query');
    return RunHistoryPage(
      items: (json['data'] as List)
          .map((item) => RunSummary.fromJson(item as Map<String, dynamic>))
          .toList(),
      hasMore: json['has_more'] as bool? ?? false,
      totals: RunTotals.fromJson(json['summary'] as Map<String, dynamic>?),
    );
  }

  /// GET /api/me/runs/{id} — detail + jalur lengkap.
  static Future<RunDetail> getRun(int runId) async {
    final json = await _send('GET', '/me/runs/$runId');
    return RunDetail.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/me/runs/{id}
  static Future<void> deleteRun(int runId) async {
    await _send('DELETE', '/me/runs/$runId');
  }
}
