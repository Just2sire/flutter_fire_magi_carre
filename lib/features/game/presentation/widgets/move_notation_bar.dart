import "package:carre_magic_logic/carre_magic_logic.dart";
import "package:material_ui/material_ui.dart";

import "../../../../core/extensions/build_context_extensions.dart";
import "../../../../core/theme/app_colors.dart";
import "../../../../core/theme/app_spacing.dart";

/// Displays algebraic notation of the last played move (e.g. "2. c3 — d4").
/// Collapses to nothing when [lastMove] is null. Shared between the local
/// and online game screens.
class MoveNotationBar extends StatelessWidget {
  const MoveNotationBar({
    required this.lastMove,
    required this.halfMoveCount,
    required this.boardSize,
    super.key,
  });

  final Move? lastMove;
  final int halfMoveCount;
  final int boardSize;

  String _notation() {
    if (lastMove == null) return "";
    final move = lastMove!;
    final num = ((halfMoveCount - 1) ~/ 2) + 1;
    final fromFile = String.fromCharCode(97 + move.from.col);
    final fromRank = "${boardSize - move.from.row}";
    final toFile = String.fromCharCode(97 + move.to.col);
    final toRank = "${boardSize - move.to.row}";
    return "$num. $fromFile$fromRank — $toFile$toRank";
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: lastMove == null ? 0.0 : 1.0,
      duration: AppSpacing.durationFast,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(
          _notation(),
          style: context.textTheme.bodySmall?.copyWith(
            color: AppColors.paleMint54,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
