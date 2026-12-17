import 'package:concept_nhv/application/tags/tag_preference_vector.dart';
import 'package:concept_nhv/models/comic.dart';

/// One on-demand snapshot. Rebuilding cards or requesting a second report
/// cannot accumulate samples. Only aggregate data leaves this function.
String? measureHomeFeed(Iterable<Comic> comics, TagPreferenceVector vector) {
  if (!vector.canRank || vector.isEmpty || vector.bronzeThreshold == null) {
    return null;
  }
  const target = 300;
  // Keep P84b fixed and use the same weights for both classifications.
  final baseline = TagPreferenceVector(
    weights: vector.weights,
    bronzeThreshold: 0.32,
    goldThreshold: 0.40,
    platinumThreshold: 0.55,
  );
  final seen = <String>{};
  final scores = <double>[];
  final oldCounts = {for (final tier in PreferenceTier.values) tier: 0};
  final counts = {for (final tier in PreferenceTier.values) tier: 0};
  var duplicates = 0;
  var untagged = 0;
  var unmatched = 0;
  for (final comic in comics) {
    if (!seen.add(comic.id)) {
      duplicates++;
      continue;
    }
    final ids = comic.effectiveTagIds;
    final score = vector.scoreComic(ids);
    scores.add(score);
    if (ids.isEmpty) {
      untagged++;
    } else if (score == 0) {
      unmatched++;
    }
    oldCounts.update(baseline.tierFor(ids), (count) => count + 1);
    counts.update(vector.tierFor(ids), (count) => count + 1);
    if (scores.length == target) break;
  }
  final n = scores.length;
  if (n == 0) return null;
  scores.sort();
  String percent(int count) => (100 * count / n).toStringAsFixed(2);
  String share(int count) => '$count (${percent(count)}%)';
  String percentile(int p) =>
      scores[((n - 1) * p / 100).round()].toStringAsFixed(4);
  String compare(PreferenceTier tier) =>
      '${share(oldCounts[tier]!)} → ${share(counts[tier]!)}';
  int goldOrHigher(Map<PreferenceTier, int> totals) =>
      totals[PreferenceTier.gold]! + totals[PreferenceTier.platinum]!;
  final before = n - oldCounts[PreferenceTier.none]!;
  final after = n - counts[PreferenceTier.none]!;
  final date = DateTime.now().toIso8601String().split('T').first;
  return [
    'P84c $date · ${n == target ? "complete" : "partial"} $n/$target',
    'Duplicates $duplicates · Zero ${untagged + unmatched}',
    'Untagged $untagged · Unmatched $unmatched',
    for (final p in [50, 75, 90, 95, 98, 99]) 'P$p  ${percentile(p)}',
    'Max  ${percentile(100)}',
    'P84b → P84c',
    'None  ${compare(PreferenceTier.none)}',
    'Bronze  ${compare(PreferenceTier.bronze)}',
    'Gold  ${compare(PreferenceTier.gold)}',
    'Platinum  ${compare(PreferenceTier.platinum)}',
    'Gold or higher  ${share(goldOrHigher(oldCounts))} → ${share(goldOrHigher(counts))}',
    'Badged  ${share(before)} → ${share(after)}',
    'Change  ${percent(after - before)} pp',
  ].join('\n');
}
