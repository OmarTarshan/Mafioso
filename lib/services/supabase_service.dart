import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/case_model.dart';

class SecretCardData {
  final String playerId;
  final String displayName;
  final RoleModel role;
  final bool isMafioso;
  final String? partnerLabel;

  const SecretCardData({
    required this.playerId,
    required this.displayName,
    required this.role,
    required this.isMafioso,
    this.partnerLabel,
  });

  factory SecretCardData.fromJson(Map<String, dynamic> json) {
    final rawIsMafioso = json['is_mafioso'];
    if (rawIsMafioso is! bool) {
      throw Exception('بيانات الدور السري غير مكتملة، أعد المحاولة.');
    }

    final stance =
        (json['assigned_role_stance'] ?? json['role_stance'] ?? '').toString().trim();
    if (stance.isEmpty) {
      throw Exception('موقف الشخصية غير متوفر بعد، أعد المحاولة.');
    }

    final roleName = (json['role_name'] ?? '').toString().trim();
    final roleJob = (json['role_job'] ?? '').toString().trim();
    final avatarKey = json['avatar_key']?.toString();

    final partner = (json['partner_label'] ?? '').toString().trim();
    final partnerName = (json['partner_name'] ?? '').toString().trim();
    final partnerRole = (json['partner_role_title'] ?? '').toString().trim();
    final resolvedPartner = partner.isNotEmpty
        ? partner
        : (partnerName.isNotEmpty
            ? (partnerRole.isNotEmpty ? '$partnerName ($partnerRole)' : partnerName)
            : null);

    return SecretCardData(
      playerId: (json['player_id'] ?? '').toString(),
      displayName: (json['display_name'] ?? '').toString(),
      role: RoleModel(
        id: (json['role_id'] ?? '').toString(),
        name: roleName,
        job: roleJob,
        stance: stance,
        avatarKey: avatarKey,
      ),
      isMafioso: rawIsMafioso,
      partnerLabel: resolvedPartner,
    );
  }
}

class SupabaseService {
  static const Duration _rpcTimeout = Duration(seconds: 10);
  bool _initialized = false;
  Future<String?>? _authInFlight;

  bool get isAvailable => _initialized && SupabaseConfig.isConfigured;

  SupabaseClient get _client => Supabase.instance.client;

  String? get currentUserId =>
      isAvailable ? _client.auth.currentUser?.id : null;

  Future<void> init() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
      _initialized = true;
      // Warm up anonymous auth once in the background
      unawaited(ensureAnonymousAuth());
    } catch (_) {
      _initialized = false;
    }
  }

  Future<String?> ensureAnonymousAuth() async {
    if (!isAvailable) return null;
    if (_client.auth.currentUser != null) {
      return _client.auth.currentUser!.id;
    }
    _authInFlight ??= _signInOnce();
    try {
      return await _authInFlight;
    } finally {
      _authInFlight = null;
    }
  }

  Future<String?> _signInOnce() async {
    try {
      final res = await _client.auth
          .signInAnonymously()
          .timeout(_rpcTimeout);
      return res.user?.id;
    } catch (_) {
      return null;
    }
  }

  /// Fast 1-round-trip Room Creation via `create_room_with_host` RPC.
  Future<Map<String, dynamic>> createRoom({
    required String hostDisplayName,
    required int timerSeconds,
  }) async {
    final userId = await ensureAnonymousAuth();
    if (userId == null) {
      throw Exception('تعذر الاتصال بالإنترنت لإنشاء الغرفة. تأكد من الشبكة.');
    }

    try {
      final res = await _client
          .rpc(
            'create_room_with_host',
            params: {
              'p_display_name': hostDisplayName.trim(),
              'p_timer_seconds': timerSeconds,
            },
          )
          .timeout(_rpcTimeout);

      if (res is Map) {
        return Map<String, dynamic>.from(res);
      }
      throw Exception('تعذر إنشاء الغرفة، حاول مرة تانية.');
    } on TimeoutException {
      throw Exception('الاتصال بطيء جداً، جرب مرة تانية.');
    } on PostgrestException catch (e) {
      throw Exception(e.message.isNotEmpty ? e.message : 'تعذر إنشاء الغرفة.');
    }
  }

  /// Fast 1-round-trip Room Join via `join_room_by_code` RPC.
  Future<Map<String, dynamic>> joinRoom({
    required String rawCode,
    required String displayName,
  }) async {
    final userId = await ensureAnonymousAuth();
    if (userId == null) {
      throw Exception('تعذر الاتصال بالإنترنت للانضمام للغرفة. تأكد من الشبكة.');
    }

    final code = rawCode.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (code.length != 6) {
      throw Exception('كود الغرفة لازم يكون 6 حروف أو أرقام.');
    }

    try {
      final res = await _client
          .rpc(
            'join_room_by_code',
            params: {
              'p_code': code,
              'p_display_name': displayName.trim(),
            },
          )
          .timeout(_rpcTimeout);

      if (res is Map) {
        return Map<String, dynamic>.from(res);
      }
      throw Exception('تعذر الانضمام للغرفة، حاول مرة تانية.');
    } on TimeoutException {
      throw Exception('الاتصال بطيء جداً، جرب مرة تانية.');
    } on PostgrestException catch (e) {
      throw Exception(
        e.message.isNotEmpty ? e.message : 'كود الغرفة غير صحيح أو انتهت صلاحيتها.',
      );
    }
  }

  Future<Map<String, dynamic>?> fetchRoom(String roomId) async {
    if (!isAvailable) return null;
    return await _client
        .from('rooms')
        .select()
        .eq('id', roomId)
        .maybeSingle()
        .timeout(_rpcTimeout);
  }

  Future<List<Map<String, dynamic>>> fetchPublicPlayers(String roomId) async {
    if (!isAvailable) return const [];
    final rows = await _client
        .from('room_players_public')
        .select()
        .eq('room_id', roomId)
        .order('joined_at', ascending: true)
        .timeout(_rpcTimeout);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchVotes({
    required String roomId,
    required int roundNumber,
    required String phase,
  }) async {
    if (!isAvailable) return const [];
    final rows = await _client
        .from('room_votes')
        .select()
        .eq('room_id', roomId)
        .eq('round_number', roundNumber)
        .eq('phase', phase)
        .timeout(_rpcTimeout);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Fetches the caller's secret card via `get_my_secret_card`. Never silently returns fake defaults!
  Future<SecretCardData> fetchMySecretCard(String roomId) async {
    if (!isAvailable) {
      throw Exception('الاتصال غير متاح لتحميل بطاقتك السرية.');
    }
    final res = await _client
        .rpc('get_my_secret_card', params: {'p_room_id': roomId})
        .timeout(_rpcTimeout);

    if (res is Map) {
      return SecretCardData.fromJson(Map<String, dynamic>.from(res));
    }
    throw Exception('لم يتم العثور على بطاقتك السرية، اضغط إعادة المحاولة.');
  }

  /// Atomic server-side role & mafioso assignment via `start_online_game` RPC.
  Future<void> startOrRematchRoom({
    required String roomId,
    required CaseModel caseModel,
  }) async {
    if (!isAvailable) return;
    try {
      await _client
          .rpc(
            'start_online_game',
            params: {
              'p_room_id': roomId,
              'p_case_payload': caseModel.toJson(),
            },
          )
          .timeout(_rpcTimeout);
    } on TimeoutException {
      throw Exception('الاتصال بطيء أثناء توزيع الأدوار، جرب مرة تانية.');
    } on PostgrestException catch (e) {
      throw Exception(e.message.isNotEmpty ? e.message : 'تعذر بدء الجولة.');
    }
  }

  Future<void> updateRoom(String roomId, Map<String, dynamic> fields) async {
    if (!isAvailable) return;
    await _client.from('rooms').update(fields).eq('id', roomId).timeout(_rpcTimeout);
  }

  Future<void> setSelfReady({
    required String roomId,
    required bool isReady,
  }) async {
    final userId = currentUserId;
    if (!isAvailable || userId == null) return;
    await _client
        .from('room_players')
        .update({'is_ready': isReady})
        .eq('room_id', roomId)
        .eq('user_id', userId)
        .timeout(_rpcTimeout);
  }

  Future<void> castVote({
    required String roomId,
    required int roundNumber,
    required String phase,
    required String voterPlayerId,
    required String targetPlayerId,
  }) async {
    if (!isAvailable) return;
    await _client.from('room_votes').insert({
      'room_id': roomId,
      'round_number': roundNumber,
      'phase': phase,
      'voter_player_id': voterPlayerId,
      'target_player_id': targetPlayerId,
    }).timeout(_rpcTimeout);
  }

  Future<void> claimHostTransfer({
    required String roomId,
    required String newHostUserId,
  }) async {
    if (!isAvailable) return;
    await _client.rpc(
      'claim_host_transfer',
      params: {
        'p_room_id': roomId,
        'p_new_host_user_id': newHostUserId,
      },
    ).timeout(_rpcTimeout);
  }

  Future<void> eliminatePlayerAsHost({
    required String roomId,
    required String targetPlayerId,
  }) async {
    if (!isAvailable) return;
    await _client.rpc(
      'eliminate_player_as_host',
      params: {
        'p_room_id': roomId,
        'p_target_player_id': targetPlayerId,
      },
    ).timeout(_rpcTimeout);
  }

  Future<void> leaveRoom(String roomId) async {
    final userId = currentUserId;
    if (!isAvailable || userId == null) return;
    try {
      await _client
          .from('room_players')
          .delete()
          .eq('room_id', roomId)
          .eq('user_id', userId)
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  /// Generates a brand new Egyptian case via the secure Edge Function (Gemini 3.5 Flash Lite).
  Future<CaseModel> generateAiCase({String? themeIdea}) async {
    if (!isAvailable) {
      throw Exception('ميزة توليد القضايا بالذكاء الاصطناعي تحتاج اتصالاً بالخدمة.');
    }
    await ensureAnonymousAuth();
    final response = await _client.functions
        .invoke(
          'generate-mafioso-case',
          body: {
            if ((themeIdea ?? '').trim().isNotEmpty) 'theme': themeIdea!.trim(),
          },
        )
        .timeout(const Duration(seconds: 25));

    if (response.status != 200) {
      final errData = response.data;
      final msg = (errData is Map && errData['error'] != null)
          ? errData['error'].toString()
          : 'تعذر توليد قضية جديدة الآن، جرب مرة تانية.';
      throw Exception(msg);
    }

    final data = response.data as Map<String, dynamic>;
    final caseJson = Map<String, dynamic>.from(data['case'] as Map);
    return CaseModel.fromJson(caseJson);
  }

  /// Subscribes to Postgres Changes + Realtime Broadcast + Presence for instant (<200ms) sync.
  RealtimeChannel subscribeToRoom({
    required String roomId,
    required String userId,
    required void Function() onDatabaseChanged,
    required void Function(Set<String> onlineUserIds) onPresenceSync,
  }) {
    final channel = _client.channel(
      'mafioso_room_$roomId',
      opts: const RealtimeChannelConfig(self: false),
    );

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'rooms',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: roomId,
          ),
          callback: (_) => onDatabaseChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_players',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onDatabaseChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_votes',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onDatabaseChanged(),
        )
        // Instant Broadcast events so peer devices refresh immediately without waiting on RLS
        .onBroadcast(
          event: 'player_joined',
          callback: (_) => onDatabaseChanged(),
        )
        .onBroadcast(
          event: 'phase_changed',
          callback: (_) => onDatabaseChanged(),
        )
        .onBroadcast(
          event: 'vote_cast',
          callback: (_) => onDatabaseChanged(),
        )
        .onBroadcast(
          event: 'ready_toggled',
          callback: (_) => onDatabaseChanged(),
        )
        .onPresenceSync((_) {
          final states = channel.presenceState();
          final online = <String>{};
          for (final s in states) {
            for (final p in s.presences) {
              final uid = p.payload['user_id']?.toString();
              if (uid != null && uid.isNotEmpty) {
                online.add(uid);
              }
            }
          }
          onPresenceSync(online);
        })
        .subscribe((status, _) async {
          if (status == RealtimeSubscribeStatus.subscribed) {
            await channel.track({
              'user_id': userId,
              'online_at': DateTime.now().toIso8601String(),
            });
            // Notify peers that we joined/reconnected
            await broadcastEvent(channel, 'player_joined');
          }
        });

    return channel;
  }

  Future<void> broadcastEvent(RealtimeChannel? channel, String event) async {
    if (channel == null || !isAvailable) return;
    try {
      await channel.sendBroadcastMessage(
        event: event,
        payload: {'ts': DateTime.now().millisecondsSinceEpoch},
      );
    } catch (_) {}
  }

  Future<void> unsubscribeChannel(RealtimeChannel? channel) async {
    if (channel != null && isAvailable) {
      try {
        await _client.removeChannel(channel);
      } catch (_) {}
    }
  }
}
