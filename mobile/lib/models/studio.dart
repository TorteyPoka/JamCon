import 'dart:typed_data';

import '../core/constants/app_constants.dart';
import 'studio_shift.dart';

class StudioReview {
  final String author;
  final String when;
  final String text;

  const StudioReview({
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

  /// Whether JamCon has checked the studio. Artists do not see it before.
  final bool approved;
  final List<StudioReview> reviews;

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
    this.approved = true,
    this.reviews = const [],
    Map<String, bool>? facilities,
    this.image = 'assets/images/studio_audio_temple.jpg',
    this.gridImage = 'assets/images/discover_audio_temple.jpg',
    this.heroImages = const ['assets/images/studio_hero.jpg'],
    this.photos = const [],
    String? thumbnail,
  }) : thumbnail = thumbnail ?? image,
       shifts = shifts ?? List.of(AppConstants.defaultShifts),
       facilities = facilities ?? {};

  int get ratePerHour => ratePerShift ~/ StudioShift.hours;
  set ratePerHour(int value) => ratePerShift = value * StudioShift.hours;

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
