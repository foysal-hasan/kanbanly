import 'package:kanbanly/core/core.dart';

/// Onboarding illustration: a board with a card on its way to the next column.
class BoardArt extends StatelessWidget {
  const BoardArt({super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF075985)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) => FittedBox(
          // Fills wide headers and stays complete on tall slides.
          fit: box.maxWidth > box.maxHeight ? BoxFit.cover : BoxFit.contain,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: 360,
            height: 360,
            child: Stack(
              children: [
                const Positioned(
                  left: 24,
                  top: 44,
                  child: _ArtLane(
                    title: 'Doing',
                    cards: [('Rebuild checkout', Color(0xFFF97316)), null],
                  ),
                ),
                const Positioned(
                  left: 194,
                  top: 44,
                  child: _ArtLane(
                    title: 'Review',
                    cards: [
                      ('Icon set v2', Color(0xFFC026D3)),
                      ('Search ranking', Color(0xFF0D9488)),
                    ],
                  ),
                ),
                Positioned(
                  left: 84,
                  top: 190,
                  child: Transform.rotate(
                    angle: 0.09,
                    child: const _ArtCard(
                      title: 'Fix map crash',
                      color: Color(0xFFDC2626),
                      lifted: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ArtLane extends StatelessWidget {
  const _ArtLane({required this.title, required this.cards});

  final String title;

  /// Title and label colour of each card. Null draws an empty slot.
  final List<(String, Color)?> cards;

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    height: 272,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text(
          title,
          style: context.text.titleMedium?.copyWith(color: Colors.white),
        ),
        for (final card in cards)
          if (card case (final title, final color))
            _ArtCard(title: title, color: color)
          else
            Container(
              height: 76,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white54),
              ),
            ),
      ],
    ),
  );
}

class _ArtCard extends StatelessWidget {
  const _ArtCard({
    required this.title,
    required this.color,
    this.lifted = false,
  });

  final String title;
  final Color color;
  final bool lifted;

  @override
  Widget build(BuildContext context) => Container(
    width: 126,
    height: 76,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        if (lifted)
          const BoxShadow(
            color: Color(0x55000000),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 34,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        Text(
          title,
          maxLines: 2,
          style: context.text.labelLarge?.copyWith(
            color: const Color(0xFF0F172A),
            height: 1.2,
          ),
        ),
      ],
    ),
  );
}
