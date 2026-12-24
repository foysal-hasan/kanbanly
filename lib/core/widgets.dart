import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data.dart';
import 'theme.dart';

/// Renders loading, failure, empty and ready states of a [CollectionCubit].
class CollectionView<T extends Entity> extends StatelessWidget {
  const CollectionView({super.key, required this.builder, this.empty});

  final Widget Function(BuildContext context, List<T> items) builder;

  /// Shown when the collection has no items. Defaults to calling [builder].
  final Widget? empty;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CollectionCubit<T>, CollectionState<T>>(
        builder: (context, state) {
          if (state.items.isEmpty) {
            if (state.status == LoadStatus.loading) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              );
            }
            if (state.status == LoadStatus.failure) {
              return EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load',
                message: state.error,
                actionLabel: 'Try again',
                onAction: context.read<CollectionCubit<T>>().load,
              );
            }
            if (empty != null) return empty!;
          }
          return builder(context, state.items);
        },
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Gap.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: context.colors.primary),
          ),
          const SizedBox(height: Gap.lg),
          Text(
            title,
            style: context.text.titleLarge,
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: Gap.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: Gap.xl),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.only(top: Gap.xl, bottom: Gap.md),
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: context.text.titleLarge?.copyWith(fontSize: 19),
          ),
        ),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Text(
                actionLabel!,
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Bordered surface with optional tap handling.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.onChanged,
    this.hint = 'Search',
    this.controller,
  });

  final ValueChanged<String> onChanged;
  final String hint;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search_rounded),
    ),
  );
}

/// Horizontally scrolling single-choice chips.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelected,
    this.labelOf,
    this.padding = EdgeInsets.zero,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T value)? labelOf;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: padding,
    child: Row(
      spacing: Gap.sm,
      children: [
        for (final value in values)
          ChoiceChip(
            label: Text(
              labelOf?.call(value) ?? '$value',
              style: TextStyle(
                color: value == selected
                    ? context.colors.onPrimary
                    : context.colors.onSurface,
              ),
            ),
            selected: value == selected,
            onSelected: (_) => onSelected(value),
          ),
      ],
    ),
  );
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.color, this.icon});

  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? context.colors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon != null) Icon(icon, size: 13, color: tone),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall?.copyWith(
                color: tone,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 99,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: context.colors.outlineVariant),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Decrease',
          visualDensity: VisualDensity.compact,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        SizedBox(
          width: 24,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: context.text.titleSmall,
          ),
        ),
        IconButton(
          tooltip: 'Increase',
          visualDensity: VisualDensity.compact,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
      ],
    ),
  );
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color,
    this.caption,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? color;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? context.colors.primary;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: tone, size: 22),
            const SizedBox(height: 10),
          ],
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: context.text.titleLarge),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          if (caption != null)
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall?.copyWith(color: tone),
            ),
        ],
      ),
    );
  }
}

/// Offline artwork: a seeded gradient with abstract shapes and an icon.
class ArtTile extends StatelessWidget {
  const ArtTile({
    super.key,
    required this.color,
    this.icon,
    this.seed = 0,
    this.radius = 0,
    this.iconSize,
    this.child,
  });

  final Color color;
  final IconData? icon;

  /// Changes the arrangement of background shapes.
  final int seed;
  final double radius;
  final double? iconSize;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: CustomPaint(
      painter: _ArtPainter(color, seed),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = math.min(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 120.0,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 120.0,
          );
          return Stack(
            fit: StackFit.passthrough,
            children: [
              if (icon != null)
                Center(
                  child: Icon(
                    icon,
                    size: iconSize ?? side * 0.44,
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                ),
              ?child,
            ],
          );
        },
      ),
    ),
  );
}

class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.color, this.seed);

  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed * 7919 + 13);
    final hsl = HSLColor.fromColor(color);
    final light = hsl
        .withLightness((hsl.lightness + 0.16).clamp(0.0, 0.78))
        .withHue((hsl.hue + 18) % 360)
        .toColor();
    final dark = hsl
        .withLightness((hsl.lightness - 0.12).clamp(0.08, 1.0))
        .toColor();
    final rect = Offset.zero & size;
    canvas
      ..clipRect(rect)
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, color, dark],
          ).createShader(rect),
      );
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        size.longestSide * (0.18 + random.nextDouble() * 0.28),
        Paint()
          ..color = Colors.white.withValues(
            alpha: 0.05 + random.nextDouble() * 0.08,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.color != color || old.seed != seed;
}

/// Circle with initials, coloured from the name.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44, this.color});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final hue = name.codeUnits
        .fold<int>(0, (sum, c) => (sum * 31 + c) % 360)
        .toDouble();
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first.toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? HSLColor.fromAHSL(1, hue, 0.48, 0.46).toColor(),
      ),
      child: Text(
        initials,
        style: context.text.labelLarge?.copyWith(
          color: Colors.white,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  const RatingStars(this.rating, {super.key, this.size = 16, this.onChanged});

  final double rating;
  final double size;

  /// Makes the stars tappable when provided.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(i),
          child: Icon(
            rating >= i - 0.25
                ? Icons.star_rounded
                : rating >= i - 0.75
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded,
            size: size,
            color: const Color(0xFFF5A524),
          ),
        ),
    ],
  );
}
