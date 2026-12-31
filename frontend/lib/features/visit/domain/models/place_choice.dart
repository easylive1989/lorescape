import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:equatable/equatable.dart';

/// 「我在這裡」的答案：附近的某個景點，或使用者自己取的名字。
class PlaceChoice extends Equatable {
  const PlaceChoice({
    required this.name,
    this.placeId,
    this.address = '',
    this.location,
  });

  PlaceChoice.fromPlace(Place place)
    : name = place.name,
      placeId = place.id,
      address = place.address,
      location = place.location;

  final String name;
  final String? placeId;
  final String address;
  final PlaceLocation? location;

  @override
  List<Object?> get props => [name, placeId, address, location];
}
