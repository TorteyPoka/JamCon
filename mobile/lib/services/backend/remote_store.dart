import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/helpers.dart';
import '../../models/app_user.dart';
import '../../models/booking.dart';
import '../../models/studio.dart';
import '../../models/studio_shift.dart';

/// The rows a signed-in person sees, as the database returned them. Kept on
/// the phone too, so that tickets open without a connection.
typedef Snapshot = Map<String, dynamic>;

/// Reads from and writes to Supabase. The rules live in the database, see
/// `supabase/migrations`.
class RemoteStore {
  RemoteStore(this._client);

  final SupabaseClient _client;

  String get _me => _client.auth.currentUser!.id;

  // ---- Reading ----

  Future<Snapshot> load() async {
    final profile = await _client
        .from('profiles')
        .select()
        .eq('id', _me)
        .single();
    final manager = profile['role'] == 'manager';
    if (manager) await _ensureStudio('${profile['full_name']}');

    const studioColumns =
        '*, studio_photos(id, path, position), '
        'reviews(author, body, created_at)';
    final studios = _client.from('studios').select(studioColumns);
    final results = await Future.wait<dynamic>([
      manager ? studios.eq('owner_id', _me) : studios.order('name').limit(500),
      _client
          .from('bookings')
          .select(
            '*, booking_codes(code), payments(status, trx_id, refund_reason)',
          )
          .not('status', 'in', '(hold,expired)')
          .order('created_at', ascending: false)
          .limit(500),
      _client
          .from('notifications')
          .select('id, kind, booking_id, read_at')
          .inFilter('kind', ['booking_confirmed', 'booking_cancelled'])
          .order('created_at', ascending: false)
          .limit(50),
      _client.from('bookmarks').select('studio_id'),
      _client
          .from('studio_views')
          .select('studio_id')
          .order('viewed_at')
          .limit(50),
      _client.from('jam_notes').select('lines').maybeSingle(),
      _client.from('shift_settings').select(),
      _client.from('payout_accounts').select().maybeSingle(),
    ]);
    final studioRows = results[0] as List;
    return {
      'user_id': _me,
      'email': _client.auth.currentUser!.email,
      'profile': profile,
      'studios': studioRows,
      'bookings': results[1],
      'notifications': results[2],
      'bookmarks': results[3],
      'views': results[4],
      'notes': results[5]?['lines'] ?? <String>[],
      'shift_settings': results[6],
      'payout_account': results[7],
      'payout_balance': manager && studioRows.isNotEmpty
          ? await _client.rpc<int?>(
              'payout_balance',
              params: {'studio': studioRows.first['id']},
            )
          : 0,
    };
  }

  /// A manager's first sign-in registers the studio, which then waits for
  /// approval.
  Future<void> _ensureStudio(String owner) async {
    final mine = await _client
        .from('studios')
        .select('id')
        .eq('owner_id', _me)
        .maybeSingle();
    if (mine != null) return;
    await _client.from('studios').insert({
      'owner_id': _me,
      'name': '$owner Studio'.trim(),
      'location': 'Dhaka',
      'rate_per_shift': 1500,
      'facilities': {
        for (final name in const [
          'AC', 'Drums', 'Guitar Amps', 'Bass Amp', 'Mixer', //
          'Soundproofed', 'Mic Setup',
        ])
          name: false,
      },
    });
  }

  /// The open shifts of [studioId] on [days] days from [from], by date.
  Future<Map<String, Set<StudioShift>>> openShifts(
    String studioId,
    DateTime from,
    int days,
  ) async {
    final rows = await _client.rpc<List<dynamic>>(
      'open_shifts',
      params: {'studio': studioId, 'from_day': formatDate(from), 'days': days},
    );
    final open = {
      for (var i = 0; i < days; i++)
        formatDate(DateTime(from.year, from.month, from.day + i)):
            <StudioShift>{},
    };
    for (final row in rows) {
      open[row['day']]?.add(StudioShift.values.byName(row['slot'] as String));
    }
    return open;
  }

  /// Calls [onChange] whenever the signed-in person gets a notification.
  RealtimeChannel listen(void Function() onChange) => _client
      .channel('notifications')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'notifications',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: _me,
        ),
        callback: (_) => onChange(),
      )
      .subscribe();

  Future<void> stopListening(RealtimeChannel channel) =>
      _client.removeChannel(channel);

  // ---- The copy on the phone ----

  static const _cacheKey = 'snapshot';

  Future<Snapshot?> cached() async {
    final text = (await SharedPreferences.getInstance()).getString(_cacheKey);
    if (text == null) return null;
    final snapshot = jsonDecode(text) as Snapshot;
    return snapshot['user_id'] == _client.auth.currentUser?.id
        ? snapshot
        : null;
  }

  Future<void> cache(Snapshot snapshot) async =>
      (await SharedPreferences.getInstance()).setString(
        _cacheKey,
        jsonEncode(snapshot),
      );

  Future<void> clearCache() async =>
      (await SharedPreferences.getInstance()).remove(_cacheKey);

  // ---- Rows to models ----

  AppUser userOf(Snapshot snapshot) {
    final profile = snapshot['profile'] as Map;
    final name = '${profile['full_name']}';
    final email = '${snapshot['email'] ?? ''}';
    return AppUser(
      id: '${profile['id']}',
      name: name.isEmpty ? email.split('@').first : name,
      email: email,
      phone: '${profile['phone']}',
      role: profile['role'] == 'manager' ? UserRole.studio : UserRole.artist,
      photo: _url('avatars', profile['photo_path']),
    );
  }

  String? _url(String bucket, dynamic path) => path == null
      ? null
      : _client.storage.from(bucket).getPublicUrl(path as String);

  Studio studioOf(Map<dynamic, dynamic> row) {
    final photoRows = List.of(row['studio_photos'] as List)
      ..sort((a, b) => (a['position'] as int) - (b['position'] as int));
    final photos = [
      for (final photo in photoRows) _url('studio-photos', photo['path'])!,
    ];
    const placeholder = 'assets/images/studio_cover.jpg';
    final first = photos.firstOrNull ?? placeholder;
    return Studio(
      id: '${row['id']}',
      ownerId: '${row['owner_id']}',
      name: '${row['name']}',
      location: '${row['location']}',
      address: '${row['address']}',
      landmark: '${row['landmark']}',
      phone: '${row['phone']}',
      description: '${row['description']}',
      room: '${row['room']}',
      ratePerShift: row['rate_per_shift'] as int,
      rating: (row['rating'] as num).toDouble(),
      reviewCount: row['review_count'] as int,
      online: row['online'] as bool,
      approved: row['approval'] == 'approved',
      shifts: [
        for (final slot in row['shifts'] as List)
          StudioShift.values.byName('$slot').key,
      ],
      facilities: Map<String, bool>.from(row['facilities'] as Map),
      reviews: [
        for (final review in row['reviews'] as List)
          StudioReview(
            author: '${review['author']}',
            when: Format.ago(DateTime.parse('${review['created_at']}')),
            text: '${review['body']}',
          ),
      ],
      image: first,
      gridImage: first,
      heroImages: photos.isEmpty ? const [placeholder] : photos,
      photos: photos,
    );
  }

  Booking bookingOf(Map<dynamic, dynamic> row) {
    final payments = row['payments'] as List;
    // An advance that came too late for its shift belongs to no booking.
    final payment = payments
        .where((p) => p['refund_reason'] != 'shift_unavailable')
        .where((p) => p['trx_id'] != null)
        .firstOrNull;
    return Booking(
      id: '${row['reference']}',
      uid: '${row['id']}',
      reference: '${row['reference']}',
      studioId: '${row['studio_id']}',
      studioName: '${row['studio_name']}',
      artistId: '${row['artist_id'] ?? ''}',
      artistName: '${row['artist_name']}',
      artistPhoto: _url('avatars', row['artist_photo']),
      room: '${row['room']}',
      session: '',
      date: '${row['day']}',
      shift: StudioShift.values.byName('${row['slot']}').key,
      total: row['total'] as int,
      advance: row['advance'] as int,
      paymentMethod: 'bKash',
      trxId: '${payment?['trx_id'] ?? ''}',
      verificationCode: '${row['booking_codes']?['code'] ?? ''}',
      status: switch (row['status']) {
        'in_progress' => BookingStatus.inProgress,
        'completed' => BookingStatus.completed,
        'cancelled' => BookingStatus.cancelled,
        _ => BookingStatus.confirmed,
      },
      refunded: const {
        'refund_pending',
        'refunded',
      }.contains(payment?['status']),
      deskPaid: row['desk_paid_at'] != null,
      createdAt: DateTime.parse('${row['confirmed_at'] ?? row['created_at']}')
          .toLocal(),
    );
  }

  // ---- The profile ----

  Future<void> saveProfile(Map<String, dynamic> values) =>
      _client.from('profiles').update(values).eq('id', _me);

  Future<void> savePhoto(Uint8List bytes, {String? replaces}) async {
    final path = await _upload('avatars', bytes);
    await saveProfile({'photo_path': path});
    if (replaces != null) await _delete('avatars', replaces);
  }

  Future<void> savePayoutAccount(String holder, String number) => _client
      .from('payout_accounts')
      .upsert({'manager_id': _me, 'holder': holder, 'number': number});

  /// Files first: afterwards nobody is left who may remove them.
  Future<void> deleteAccount() async {
    final files = <(String, String)>[];
    for (final bucket in const ['avatars', 'studio-photos']) {
      for (final file in await _client.storage.from(bucket).list(path: _me)) {
        files.add((bucket, '$_me/${file.name}'));
      }
    }
    await _client.rpc<void>('delete_my_account');
    for (final (bucket, path) in files) {
      // The session still counts until its token runs out.
      await _client.storage.from(bucket).remove([path]).catchError((_) {
        return <FileObject>[];
      });
    }
  }

  Future<String> _upload(String bucket, Uint8List bytes) async {
    final png = bytes.length > 3 && bytes[0] == 0x89 && bytes[1] == 0x50;
    final webp = bytes.length > 11 && bytes[8] == 0x57 && bytes[9] == 0x45;
    final type = png
        ? 'png'
        : webp
        ? 'webp'
        : 'jpeg';
    final path = '$_me/${DateTime.now().microsecondsSinceEpoch}.$type';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: 'image/$type'),
        );
    return path;
  }

  /// Removes the file behind a public address made by [_url].
  Future<void> _delete(String bucket, String url) async {
    final path = _pathOf(bucket, url);
    if (path != null) await _client.storage.from(bucket).remove([path]);
  }

  static String? _pathOf(String bucket, String url) {
    final parts = url.split('/public/$bucket/');
    return parts.length == 2 ? Uri.decodeFull(parts.last) : null;
  }

  // ---- The artist's things ----

  Future<void> setBookmark(String studioId, bool saved) => saved
      ? _client.from('bookmarks').upsert({'studio_id': studioId})
      : _client.from('bookmarks').delete().eq('studio_id', studioId);

  Future<void> markViewed(String studioId) =>
      _client.from('studio_views').upsert({
        'studio_id': studioId,
        'viewed_at': DateTime.now().toUtc().toIso8601String(),
      });

  Future<void> saveNotes(List<String> lines) =>
      _client.from('jam_notes').upsert({'user_id': _me, 'lines': lines});

  // ---- The manager's studio ----

  Future<void> saveStudio(Studio studio) => _client
      .from('studios')
      .update({
        'name': studio.name,
        'location': studio.location,
        'address': studio.address,
        'landmark': studio.landmark,
        'phone': studio.phone,
        'description': studio.description,
        'rate_per_shift': studio.ratePerShift,
        'facilities': studio.facilities,
        'online': studio.online,
      })
      .eq('id', studio.id);

  Future<void> addStudioPhoto(Studio studio, Uint8List bytes) async {
    final path = await _upload('studio-photos', bytes);
    await _client.from('studio_photos').insert({
      'studio_id': studio.id,
      'path': path,
      'position': studio.photos.length,
    });
  }

  Future<void> removeStudioPhoto(Studio studio, String url) async {
    await _client
        .from('studio_photos')
        .delete()
        .eq('studio_id', studio.id)
        .eq('path', _pathOf('studio-photos', url)!);
    await _delete('studio-photos', url);
  }

  Future<void> saveShifts(
    String studioId,
    DateTime day,
    Map<StudioShift, ShiftAvailability> shifts, {
    required bool weekly,
  }) => _client.rpc<void>(
    'save_shifts',
    params: {
      'studio': studioId,
      'on_day': formatDate(day),
      'statuses': {
        for (final MapEntry(:key, :value) in shifts.entries)
          key.name: value.name,
      },
      'weekly': weekly,
    },
  );

  Future<void> markNotificationsRead() => _client
      .from('notifications')
      .update({'read_at': DateTime.now().toUtc().toIso8601String()})
      .isFilter('read_at', null);

  Future<void> requestPayout(String studioId) =>
      _client.rpc<void>('request_payout', params: {'studio': studioId});

  // ---- Bookings ----

  /// Reserves a shift while the artist pays. The server sets the price.
  Future<({String uid, int advance})> holdShift(
    String studioId,
    DateTime day,
    StudioShift shift,
  ) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'hold_shift',
      params: {
        'studio': studioId,
        'on_day': formatDate(day),
        'for_slot': shift.name,
      },
    );
    return (uid: row['id'] as String, advance: row['advance'] as int);
  }

  Future<void> releaseHold(String uid) =>
      _client.rpc<void>('release_hold', params: {'booking': uid});

  /// The bKash page where the artist pays for a held shift.
  Future<Uri> startPayment(String bookingUid) async {
    final reply = await _client.functions.invoke(
      'checkout',
      body: {'booking_id': bookingUid},
    );
    return Uri.parse(reply.data['url'] as String);
  }

  Future<bool> isPaid(String bookingUid) async {
    final reply = await _client.functions.invoke(
      'checkout',
      body: {'booking_id': bookingUid, 'check': true},
    );
    return reply.data['status'] == 'confirmed';
  }

  Future<void> cancelBooking(String uid) =>
      _client.rpc<void>('cancel_booking', params: {'booking': uid});

  /// The id of the studio's booking with this code or reference.
  Future<String?> verifyCode(String input) async {
    final rows = await _client.rpc<List<dynamic>>(
      'verify_code',
      params: {'input': input},
    );
    return rows.firstOrNull?['id'] as String?;
  }

  Future<void> startSession(String uid, String code) => _client.rpc<void>(
    'start_session',
    params: {'booking': uid, 'input': code},
  );

  Future<void> markDeskPaid(String uid) =>
      _client.rpc<void>('mark_desk_paid', params: {'booking': uid});

  Future<void> completeSession(String uid) =>
      _client.rpc<void>('complete_session', params: {'booking': uid});

  // ---- Notifications on the phone ----

  Future<void> registerDevice(String token) =>
      _client.rpc<void>('register_device', params: {'device': token});

  Future<void> unregisterDevice(String token) =>
      _client.rpc<void>('unregister_device', params: {'device': token});
}
