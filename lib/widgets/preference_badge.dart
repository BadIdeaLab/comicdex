import 'package:concept_nhv/application/tags/tag_preference_vector.dart';
import 'package:flutter/material.dart';

/// Identify each tier directly, so tests assert on "a platinum badge" rather
/// than on the card happening to build one more decorated box.
const Key platinumBadgeKey = Key('comic-card-preference-platinum');
const Key goldBadgeKey = Key('comic-card-preference-gold');
const Key bronzeBadgeKey = Key('comic-card-preference-bronze');

/// Marks a comic that meets a home feed preference threshold.
///
/// Placed bottom-right of the cover: top-left belongs to the language badge
/// (P70) and top-right to the selection circle, neither of which may be
/// covered.
class PreferenceBadge extends StatelessWidget {
  const PreferenceBadge({super.key, required this.tier});

  final PreferenceTier tier;

  /// A holographic sheen, not a rainbow.
  ///
  /// The white stops between the pastels are what makes the difference: a
  /// continuous run of hues reads as a printed rainbow, while hues separated
  /// by white read as light moving across a surface. Keeping the pastels
  /// desaturated matters for the same reason — at 20 logical pixels a
  /// saturated gradient turns into coloured mud.
  static const List<Color> _platinumSheen = <Color>[
    Color(0xF2FFFFFF),
    Color(0xE0C9ECF6),
    Color(0xF2FFFFFF),
    Color(0xE0DACFF3),
    Color(0xF7FFFFFF),
    Color(0xE0F8D6E6),
    Color(0xF2FFFFFF),
    Color(0xE0F2E8C9),
    Color(0xEAFFFFFF),
  ];

  static const List<Color> _goldPlate = <Color>[
    Color(0xFFFFF0B8),
    Color(0xFFF0C862),
    Color(0xFFD9A036),
    Color(0xFFC08A26),
  ];

  static const List<Color> _bronzePlate = <Color>[
    Color(0xFFF2C6AB),
    Color(0xFFE0A17C),
    Color(0xFFC78160),
    Color(0xFFAE684A),
  ];

  @override
  Widget build(BuildContext context) {
    // Each plate also has its own silhouette at thumbnail size.
    final style = switch (tier) {
      PreferenceTier.none => null,
      PreferenceTier.bronze => (
        key: bronzeBadgeKey,
        plate: _bronzePlate,
        rim: const Color(0xCCFFDDC6),
        icon: Icons.workspace_premium,
        ink: const Color(0xFF492314),
      ),
      PreferenceTier.gold => (
        key: goldBadgeKey,
        plate: _goldPlate,
        rim: const Color(0xCCFFF3CC),
        icon: Icons.star,
        ink: const Color(0xFF6B4A12),
      ),
      PreferenceTier.platinum => (
        key: platinumBadgeKey,
        plate: _platinumSheen,
        rim: const Color(0xCCFFFFFF),
        icon: Icons.diamond,
        ink: const Color(0xFF4A5A6B),
      ),
    };
    if (style == null) return const SizedBox.shrink();

    return Positioned(
      right: 6,
      bottom: 6,
      child: IgnorePointer(
        child: Container(
          key: style.key,
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            // 45°, so the sheen runs corner to corner across the plate.
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: style.plate,
            ),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: style.rim),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x73000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Icon(style.icon, size: 13, color: style.ink),
        ),
      ),
    );
  }
}
