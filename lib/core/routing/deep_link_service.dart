import "dart:async";

import "package:app_links/app_links.dart";

import "../configs/index.dart" show Log;
import "app_routes.dart";

/// Écoute les liens `magicarre://lobby/join/<code>` (partagés depuis l'écran
/// de création d'invitation) et les traduit en route GoRouter. Ignore tout
/// autre lien `magicarre://` (ex. `auth/callback`, `auth/reset-password`),
/// gérés séparément par Supabase.
class DeepLinkService {
  DeepLinkService({required this.onJoinLink});

  /// Appelé avec le chemin GoRouter (ex. `/lobby/join/ABC123`) à ouvrir.
  final void Function(String location) onJoinLink;

  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _subscription;

  /// Consomme le lien de lancement à froid (le cas échéant), puis écoute
  /// les liens reçus pendant que l'app tourne — non-bloquant, résilient
  /// (une erreur ici ne doit jamais empêcher le démarrage de l'app).
  Future<void> init() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) _handle(initialUri);
    } on Object catch (e) {
      Log.w("Échec lecture du lien de lancement : $e");
    }

    _subscription = _appLinks.uriLinkStream.listen(
      _handle,
      onError: (Object e) => Log.w("Échec écoute des liens entrants : $e"),
    );
  }

  void _handle(Uri uri) {
    final location = _joinLocationFrom(uri);
    if (location != null) onJoinLink(location);
  }

  /// Ne reconnaît que `magicarre://lobby/join/<code>` — tout autre lien
  /// `magicarre://` (auth Supabase, futurs usages) est ignoré ici.
  static String? _joinLocationFrom(Uri uri) {
    if (uri.scheme != AppRoutes.deepLinkScheme || uri.host != "lobby") {
      return null;
    }
    if (!uri.path.startsWith("/join/")) return null;
    final inviteCode = uri.path.substring("/join/".length);
    if (inviteCode.isEmpty) return null;
    return AppRoutes.lobbyJoinPath(inviteCode);
  }

  void dispose() {
    unawaited(_subscription?.cancel());
  }
}
