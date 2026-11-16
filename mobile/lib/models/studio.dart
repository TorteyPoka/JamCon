import '../core/constants/app_constants.dart';

class Studio {
  final String id;
  final String ownerId;
  String name;
  String location;
  int ratePerShift; // BDT
  double rating;
  List<String> shifts;

  Studio({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.location,
    required this.ratePerShift,
    this.rating = 0,
    List<String>? shifts,
  }) : shifts = shifts ?? List.of(AppConstants.defaultShifts);
}
