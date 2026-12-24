import '../core/utils/app_clock.dart';
import '../core/utils/helpers.dart';
import '../models/booking.dart';
import '../models/studio.dart';
import '../models/studio_shift.dart';
import 'auth_service.dart';

/// Sample content from the Figma file, shown until the database is connected.
/// Dates are relative to today.
abstract final class DemoData {
  static const _images = 'assets/images';

  static List<Studio> studios() => [
    Studio(
      id: 's1',
      ownerId: AuthService.demoManagerId,
      name: 'Audio Temple',
      location: 'Andheri West, Mumbai',
      ratePerShift: 2400,
      rating: 4.8,
      reviewCount: 124,
      address: 'F-12, Link Road, near Metro Station, Andheri West, Mumbai',
      landmark: 'Green Building',
      phone: '+91 98200 11223',
      description:
          'Professional rehearsal space with complete soundproofing. Equipped '
          'with premium Mapex drumkit, Marshall stack and active PA speakers.',
      facilities: {
        'AC': true,
        'Drums (Mapex Black Panther)': true,
        'Guitar Amps (Marshall/Orange)': true,
        'Bass Amp (Ampeg BA-115)': true,
        'Mixer (Behringer X32)': true,
        'Soundproofed (Professional)': true,
        'Mic Setup (Shure SM58/Beta)': false,
      },
      reviews: const [
        StudioReview(
          author: 'Rohan K.',
          when: '2 days ago',
          text:
              'Acoustics are exceptional. The drums were perfectly tuned. Will '
              'book again!',
        ),
      ],
      heroImages: const [
        '$_images/studio_hero.jpg',
        '$_images/studio_audio_temple.jpg',
        '$_images/discover_audio_temple.jpg',
      ],
      photos: const [
        '$_images/studio_photo_1.jpg',
        '$_images/studio_photo_2.jpg',
        '$_images/studio_photo_3.jpg',
      ],
    ),
    Studio(
      id: 's2',
      ownerId: 'demo2',
      name: 'Amplified Rehearsals',
      location: 'Bandra East, Mumbai',
      room: 'Studio 2',
      ratePerShift: 3600,
      rating: 4.9,
      facilities: {'AC': true, 'Drums': true, 'Guitar Amps': true},
      image: '$_images/studio_amplified.jpg',
      thumbnail: '$_images/discover_amplified.jpg',
      gridImage: '$_images/discover_amplified.jpg',
      heroImages: const [
        '$_images/studio_amplified.jpg',
        '$_images/discover_amplified.jpg',
      ],
    ),
    Studio(
      id: 's3',
      ownerId: 'demo3',
      name: 'Beat Route Arena',
      location: 'Juhu, Mumbai',
      ratePerShift: 2850,
      rating: 4.7,
      facilities: {'AC': true, 'Mixer': true, 'Soundproofed': true},
      image: '$_images/discover_beat_route.jpg',
      gridImage: '$_images/discover_beat_route.jpg',
      heroImages: const ['$_images/discover_beat_route.jpg'],
    ),
    Studio(
      id: 's4',
      ownerId: 'demo4',
      name: 'Vocal Booth Pro',
      location: 'Khar, Mumbai',
      ratePerShift: 1800,
      rating: 4.5,
      facilities: {'Guitar Amps': true, 'Soundproofed': true},
      image: '$_images/studio_vocal_booth.jpg',
      gridImage: '$_images/discover_vocal_booth.jpg',
      heroImages: const [
        '$_images/discover_vocal_booth.jpg',
        '$_images/studio_vocal_booth.jpg',
      ],
    ),
  ];

  static List<Booking> bookings() => [
    _booking(
      day: 2,
      slot: StudioShift.evening,
      studio: ('s1', 'Audio Temple'),
      artist: 'Alex Johnson',
      artistId: AuthService.demoArtistId,
      artistPhoto: '$_images/avatar_artist.png',
      total: 2500,
      code: 'AUTH-7X9K2M',
      reference: 'JC-2042',
      status: BookingStatus.confirmed,
    ),
    _booking(
      day: 5,
      slot: StudioShift.afternoon,
      studio: ('s2', 'Amplified Rehearsals'),
      room: 'Studio 2',
      artist: 'Alex Johnson',
      artistId: AuthService.demoArtistId,
      total: 3700,
      reference: 'JC-3310',
      status: BookingStatus.pending,
    ),
    _booking(
      day: -3,
      slot: StudioShift.evening,
      studio: ('s3', 'Beat Route Arena'),
      room: 'Solo Rehearsal',
      artist: 'Alex Johnson',
      artistId: AuthService.demoArtistId,
      total: 2950,
      reference: 'JC-1177',
      status: BookingStatus.cancelled,
    ),
    _booking(
      day: -12,
      slot: StudioShift.night,
      studio: ('s4', 'Vocal Booth Pro'),
      artist: 'Alex Johnson',
      artistId: AuthService.demoArtistId,
      total: 1900,
      reference: 'JC-1020',
      status: BookingStatus.completed,
    ),
    _booking(
      day: 0,
      slot: StudioShift.evening,
      artist: 'Kabeer & Band',
      session: 'Live Session',
      reference: 'JC-8821',
      status: BookingStatus.inProgress,
    ),
    _booking(
      day: 0,
      slot: StudioShift.night,
      artist: 'Meera Sen',
      room: 'Vocal Booth Pro',
      session: '',
      reference: 'JC-1903',
      status: BookingStatus.confirmed,
    ),
    _booking(
      day: 1,
      slot: StudioShift.afternoon,
      artist: 'Siddharth Verma',
      artistPhoto: '$_images/artist_siddharth.png',
      room: 'Premium Stage',
      session: '',
      reference: 'JC-4091',
      status: BookingStatus.confirmed,
    ),
    _booking(
      day: -1,
      slot: StudioShift.afternoon,
      artist: 'The F16s',
      session: 'Rehearsal',
      reference: 'JC-5520',
      status: BookingStatus.completed,
    ),
    _booking(
      day: 3,
      slot: StudioShift.afternoon,
      artist: 'Siddharth Verma',
      artistPhoto: '$_images/artist_siddharth.png',
      reference: 'JC-6107',
      requestedAgo: const Duration(hours: 2),
    ),
    _booking(
      day: 4,
      slot: StudioShift.evening,
      artist: 'Parikrama Band',
      artistPhoto: '$_images/artist_parikrama.png',
      room: 'Premium Stage',
      reference: 'JC-6112',
      requestedAgo: const Duration(hours: 4),
    ),
    _booking(
      day: 6,
      slot: StudioShift.morning,
      artist: 'Aria G',
      artistPhoto: '$_images/artist_aria.png',
      room: 'Vocal Room',
      reference: 'JC-6093',
      requestedAgo: const Duration(days: 1),
    ),
  ];

  static Booking _booking({
    required int day,
    required StudioShift slot,
    required String artist,
    required String reference,
    (String, String) studio = ('s1', 'Audio Temple'),
    String? artistId,
    String? artistPhoto,
    String room = 'Room A',
    String session = 'Premium Setup',
    int total = 2500,
    String? code,
    BookingStatus status = BookingStatus.pending,
    Duration requestedAgo = const Duration(days: 2),
  }) {
    final today = AppClock.today;
    final date = DateTime(today.year, today.month, today.day + day);
    return Booking(
      id: 'JC-${formatDate(date).replaceAll('-', '')}-${reference.substring(4)}',
      reference: reference,
      studioId: studio.$1,
      studioName: studio.$2,
      artistId: artistId ?? artist,
      artistName: artist,
      artistPhoto: artistPhoto,
      date: formatDate(date),
      shift: slot.key,
      room: room,
      session: session,
      total: total,
      paymentMethod: 'bKash',
      trxId: 'DEMO',
      verificationCode: code ?? 'AUTH-${reference.substring(3)}',
      status: status,
      createdAt: AppClock.now().subtract(requestedAgo),
    );
  }

  static List<String> jamNotes() => [
    'Chop Suey for sound check',
    'November Rain cover practice',
    'Jatra (PowerSurge version)',
    'Own track 1',
    'Own track 2',
    'Own track 3',
  ];
}
