import 'engine/genome.dart';
import 'session.dart';

/// The list of filters being worked on: the whole picture's, or that of one
/// group, however deep it is.
class LayerScope {
  LayerScope(this.session, [this.groupId]);

  final Session session;
  final int? groupId;

  bool get isGroup => groupId != null;

  /// From the whole picture in: each list, and where the next group is on it.
  List<(Genome, int)>? get _way => isGroup ? session.genome.wayTo(groupId!) : null;

  /// False once the group has been removed, or undone.
  bool get exists => !isGroup || _way != null;

  /// The group itself, as the list it is on has it.
  Gene? get group {
    final at = _way?.last;
    return at?.$1.genes[at.$2];
  }

  Genome get genome => isGroup ? group?.group ?? Genome() : session.genome;

  /// Where the group itself is.
  (LayerScope, int)? get parent {
    final way = _way;
    if (way == null) return null;
    final up = way.length < 2 ? null : way[way.length - 2];
    return (LayerScope(session, up?.$1.genes[up.$2].id), way.last.$2);
  }

  /// The groups that this one is in, from the outside in.
  List<String> get outside => [
        for (final (list, i) in _way?.take(_way!.length - 1) ?? const <(Genome, int)>[]) list.genes[i].title,
      ];

  /// Whether filters here make a layer of their own, which generators fill.
  bool get isLayer {
    if (genome.start != Start.below) return genome.start == Start.empty;
    final up = parent;
    return up != null && (up.$2 < up.$1.genome.behind || up.$1.isLayer);
  }

  bool get canFlatten {
    final g = genome;
    if (!isGroup) return session.canFlatten;
    return g.active.isNotEmpty && !(g.genes.length == 1 && g.genes.single.image != null && g.genes.single.isPlain);
  }

  void apply(Genome g, String label) =>
      session.apply(isGroup ? session.genome.withGroup(groupId!, g) : g, label);

  // The pictures of a list here. Each stays the same object until something
  // changes, because a new one is drawn again.
  final _alone = Expando<(Genome, Genome)>(), _whole = Expando<(Genome, Genome)>();

  static Genome _once(Expando<(Genome, Genome)> made, Genome root, Genome g, Genome Function() make) {
    if (made[g] case (final from, final result) when identical(from, root)) return result;
    final result = make();
    made[g] = (root, result);
    return result;
  }

  /// How [g] would look here without what is in front of or around the group.
  Genome alone(Genome g) {
    if (!isGroup || g.start != Start.below) return g;
    return _once(_alone, session.genome, g, () {
      final (scope, i) = parent!;
      final list = scope.genome;
      // It changes what is below, so that has to be there to see anything.
      final below = list.copyWith(genes: [
        ...list.genes.take(i),
        list.genes[i].plain.copyWith(group: g, includesBehind: list.genes[i].includesBehind),
      ]);
      return scope.alone(i < list.behind ? below.copyWith(behind: 0, start: Start.empty) : below);
    });
  }

  /// How the whole picture would look with [g] here.
  Genome whole(Genome g) => identical(g, genome)
      ? session.genome
      : !isGroup
          ? g
          : _once(_whole, session.genome, g, () => session.genome.withGroup(groupId!, g));

  /// How to show [g] while working on it.
  Genome shown(Genome g) => session.groupInPicture ? whole(g) : alone(g);
}
