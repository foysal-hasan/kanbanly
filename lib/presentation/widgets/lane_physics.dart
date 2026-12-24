import 'package:kanbanly/core/core.dart';

/// Horizontal scrolling that comes to rest at the start of a lane.
class LanePhysics extends ScrollPhysics {
  const LanePhysics({required this.extent, super.parent});

  /// Lane width including the gap to the next one.
  final double extent;

  @override
  LanePhysics applyTo(ScrollPhysics? ancestor) =>
      LanePhysics(extent: extent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final lane = position.pixels / extent;
    final target = switch (velocity) {
      _ when velocity.abs() < tolerance.velocity => lane.roundToDouble(),
      > 0 => lane.ceilToDouble(),
      _ => lane.floorToDouble(),
    };
    final end = (target * extent).clamp(0.0, position.maxScrollExtent);
    if ((end - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      end,
      velocity,
      tolerance: tolerance,
    );
  }
}
