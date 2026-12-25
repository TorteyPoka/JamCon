import 'dart:typed_data';

import '../core/constants/app_constants.dart';
import 'studio_shift.dart';

enum StudioApproval { pending, approved, rejected }

class StudioReview {
  /// The session it is about, if the reader took part in it.
  final String bookingUid;
  final int rating;
  final String author;
  final String when;
  final String text;

  const StudioReview({
    this.bookingUid = '',
    this.rating = 5,
    required this.author,
    required this.when,
    required this.text,
  });
}

class Studio {
  final String id;
  final String ownerId;
  String name;
  String location;
  int ratePerShift; // BDT
  double rating;
  List<String> shifts;

  String address;
  String landmark;
  String phone;
  String description;
  String room;
  int reviewCount;
  bool online;

  /// Where the manager put the pin on the map.
  double? latitude;
  double? longitude;

  /// From 0 to 100, worked out from the rating and the bookings.
  double popularity;

  /// Whether JamCon has checked the studio. Artists do not see it before.
  StudioApproval approval;

  /// Why JamCon turned the studio down.
  String reviewNote;

  /// Made up for testing: bookings are paid without real money.
  final bool dummy;

  /// Who runs it. Only admins see this.
  final String ownerName;
  final List<StudioReview> reviews;

  bool get approved => approval == StudioApproval.approved;
  bool get pinned => latitude != null && longitude != null;

  /// Facility name to whether the studio currently offers it.
  final Map<String, bool> facilities;

  bool get visible => online && approved;

  /// Asset paths or web addresses: the wide card, the grid card, the booking card and the
  /// details page.
  final String image;
  final String gridImage;
  final String thumbnail;
  final List<String> heroImages;

  /// The gallery, and photos the manager added.
  final List<String> photos;
  final List<Uint8List> addedPhotos = [];

  Studio({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.location,
    required this.ratePerShift,
    this.rating = 0,
    List<String>? shifts,
    this.address = '',
    this.landmark = '',
    this.phone = '',
    this.description = '',
    this.room = 'Room A',
    this.reviewCount = 0,
    this.online = true,
    this.latitude,
    this.longitude,
    this.popularity = 0,
    this.approval = StudioApproval.approved,
    this.reviewNote = '',
    this.dummy = false,
    this.ownerName = '',
    List<StudioReview>? reviews,
    Map<String, bool>? facilities,
    this.image = 'assets/images/studio_audio_temple.jpg',
    this.gridImage = 'assets/images/discover_audio_temple.jpg',
    this.heroImages = const ['assets/images/studio_hero.jpg'],
    this.photos = const [],
    String? thumbnail,
  }) : thumbnail = thumbnail ?? image,
       reviews = reviews ?? [],
       shifts = shifts ?? List.of(AppConstants.defaultShifts),
       facilities = facilities ?? {};

  int get ratePerHour => ratePerShift ~/ StudioShift.hours;
  set ratePerHour(int value) => ratePerShift = value * StudioShift.hours;

  /// The full address, or the area while there is none.
  String get place => address.isEmpty ? location : address;

  /// `Andheri West`, from `Andheri West, Mumbai`.
  String get area => location.split(',').first.trim();

  /// `Andheri`
  String get shortArea => area.split(' ').first;

  /// Facility names without the gear model, such as `Drums`.
  List<String> get facilityLabels => [
    for (final entry in facilities.entries)
      if (entry.value) entry.key.split(' (').first,
  ];
}
