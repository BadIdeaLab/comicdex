import 'package:concept_nhv/application/tags/build_tag_preference_vector_use_case.dart';
import 'package:concept_nhv/application/tags/home_feed_measurement.dart';
import 'package:concept_nhv/application/tags/tag_preference_vector.dart';
import 'package:concept_nhv/models/comic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/fixtures/sample_comic.dart';

void main() {
  const vector = TagPreferenceVector(
    weights: {1: 0.32, 2: 0.40, 3: 0.55, 4: 0.64},
    bronzeThreshold: BuildTagPreferenceVectorUseCase.bronzeThreshold,
    goldThreshold: BuildTagPreferenceVectorUseCase.goldThreshold,
    platinumThreshold: BuildTagPreferenceVectorUseCase.platinumThreshold,
  );

  test('waits for data and an eligible vector', () {
    expect(measureHomeFeed([], vector), isNull);
    expect(
      measureHomeFeed([sampleComic()], const TagPreferenceVector.empty()),
      isNull,
    );
    const smallLibrary = TagPreferenceVector(
      weights: {1: 1},
      goldThreshold: null,
      platinumThreshold: null,
    );
    expect(measureHomeFeed([sampleComic()], smallLibrary), isNull);
  });

  test(
    'compares the same deduplicated sample including both kinds of zero',
    () {
      final comics = <Comic>[
        sampleComic(id: 'private-id'),
        sampleComic(id: 'private-id').copyWith(tagIds: [3]),
        sampleComic(id: 'gold').copyWith(tagIds: [2, 2]),
        sampleComic(id: 'platinum').copyWith(tagIds: [3]),
        sampleComic(id: 'unknown').copyWith(tagIds: [9]),
        sampleComic(id: 'empty').copyWith(tags: []),
      ];
      final report = measureHomeFeed(comics, vector)!;
      expect(report, contains('partial 5/300'));
      expect(report, contains('Duplicates 1 · Zero 2'));
      expect(report, contains('Untagged 1 · Unmatched 1'));
      expect(report, contains('P50  0.3200'));
      expect(report, contains('P84b → P84c'));
      expect(report, contains('None  2 (40.00%) → 3 (60.00%)'));
      expect(report, contains('Bronze  1 (20.00%) → 1 (20.00%)'));
      expect(report, contains('Gold  1 (20.00%) → 1 (20.00%)'));
      expect(report, contains('Platinum  1 (20.00%) → 0 (0.00%)'));
      expect(report, contains('Gold or higher  2 (40.00%) → 1 (20.00%)'));
      expect(report, contains('Badged  3 (60.00%) → 2 (40.00%)'));
      expect(report, contains('Change  -20.00 pp'));
      expect(report, isNot(contains('private-id')));
      expect(report, isNot(contains('Sample Comic')));
      expect(measureHomeFeed(comics, vector), report);
    },
  );

  test('counts platinum in gold or higher exactly once', () {
    final report = measureHomeFeed([
      sampleComic(id: 'gold').copyWith(tagIds: [3]),
      sampleComic(id: 'platinum').copyWith(tagIds: [4]),
    ], vector)!;
    expect(report, contains('Gold  0 (0.00%) → 1 (50.00%)'));
    expect(report, contains('Platinum  2 (100.00%) → 1 (50.00%)'));
    expect(report, contains('Gold or higher  2 (100.00%) → 2 (100.00%)'));
  });

  test('stops at 300 unique items and rounds the zero-based index', () {
    final comics = [
      sampleComic(id: '1'),
      for (var i = 1; i <= 301; i++)
        sampleComic(id: '$i').copyWith(tagIds: [i]),
    ];
    final report = measureHomeFeed(
      comics,
      TagPreferenceVector(
        weights: {for (var i = 1; i <= 301; i++) i: i / 1000},
        bronzeThreshold: vector.bronzeThreshold,
        goldThreshold: vector.goldThreshold,
        platinumThreshold: vector.platinumThreshold,
      ),
    )!;
    expect(report, contains('complete 300/300'));
    expect(report, contains('Duplicates 1'));
    expect(report, contains('P50  0.1510'));
    expect(report, contains('P90  0.2700'));
    expect(report, contains('P99  0.2970'));
    expect(report, contains('Max  0.3000'));
  });
}
