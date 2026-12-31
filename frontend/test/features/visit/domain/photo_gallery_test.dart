import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/visit/domain/services/photo_gallery.dart';
import 'package:flutter_test/flutter_test.dart';

const _temple = PlaceLocation(latitude: 35, longitude: 135);
const _nextToTemple = PlaceLocation(latitude: 35.001, longitude: 135);
const _farAway = PlaceLocation(latitude: 35.1, longitude: 135);

GalleryPhoto _photo(String path, {DateTime? at, PlaceLocation? where}) =>
    GalleryPhoto(path: path, takenAt: at, location: where);

List<List<String>> _group(List<GalleryPhoto> photos) => [
  for (final group in groupByPlace(photos))
    [for (final photo in group.photos) photo.path],
];

void main() {
  DateTime at(int hour, [int minute = 0]) => DateTime(2024, 5, 1, hour, minute);

  test('given photos out of order, when they are grouped, '
      'then a long pause starts a new place', () {
    expect(
      _group([
        _photo('c', at: at(15)),
        _photo('a', at: at(9)),
        _photo('b', at: at(9, 30)),
      ]),
      [
        ['a', 'b'],
        ['c'],
      ],
    );
  });

  test('given photos minutes apart, when the place is far from the last one, '
      'then they are split', () {
    expect(
      _group([
        _photo('a', at: at(9), where: _temple),
        _photo('b', at: at(9, 5), where: _nextToTemple),
        _photo('c', at: at(9, 40), where: _farAway),
      ]),
      [
        ['a', 'b'],
        ['c'],
      ],
    );
  });

  test('given a photo without a position, when it was taken in between, '
      'then it stays with the others and the group keeps its position', () {
    final groups = groupByPlace([
      _photo('a', at: at(9)),
      _photo('b', at: at(9, 5), where: _temple),
    ]);

    expect(groups.single.location, _temple);
  });

  test('given photos without a time, when they are grouped, '
      'then they come last as one group', () {
    expect(_group([_photo('x'), _photo('a', at: at(9)), _photo('y')]), [
      ['a'],
      ['x', 'y'],
    ]);
  });
}
