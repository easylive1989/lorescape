import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/visit_test_data.dart';

List<String> _kept(List<(String, int seconds, double sharpness, int hash)> s) {
  final start = DateTime(2024, 5, 1, 10);
  return [
    for (final photo in const PhotoPicker().pick(
      [
        for (final (id, seconds, _, _) in s)
          buildPhoto(id, takenAt: start.add(Duration(seconds: seconds))),
      ],
      {
        for (final (id, _, sharpness, hash) in s)
          id: PhotoQuality(sharpness: sharpness, hash: hash),
      },
    ))
      if (photo.kept) photo.id,
  ];
}

void main() {
  test('given a burst of the same scene, when picking, '
      'then only the sharpest stays', () {
    expect(
      _kept([
        ('a', 0, 80, 0xFF00),
        ('b', 2, 100, 0xFF01),
        ('c', 4, 90, 0xFF03),
        ('other', 6, 90, 0x7FFF00FF00FF0000),
      ]),
      ['b', 'other'],
    );
  });

  test('given the same scene shot again minutes later, when picking, '
      'then both stay', () {
    expect(_kept([('a', 0, 80, 0xFF), ('b', 300, 90, 0xFF)]), ['a', 'b']);
  });

  test('given one blurry photo among sharp ones, when picking, '
      'then the blurry one is dropped', () {
    expect(
      _kept([
        ('a', 0, 100, 0),
        ('blurry', 60, 10, 0xFFFFFF),
        ('c', 120, 90, 0xFFFFFF000000),
      ]),
      ['a', 'c'],
    );
  });

  test('given a photo that could not be analysed, when picking, '
      'then it is kept', () {
    final photos = [buildPhoto('a'), buildPhoto('b'), buildPhoto('unreadable')];
    final picked = const PhotoPicker().pick(photos, const {
      'a': PhotoQuality(sharpness: 10, hash: 1),
      'b': PhotoQuality(sharpness: 20, hash: 1),
    });
    expect(picked.where((photo) => photo.kept).map((photo) => photo.id), [
      'b',
      'unreadable',
    ]);
  });
}
