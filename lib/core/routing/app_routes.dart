/// Chemins de routes MagiCarré.
class AppRoutes {
  AppRoutes._();

  // ─── Bootstrap ────────────────────────────
  static const String root = "/";
  static const String onboarding = "/onboarding";

  // ─── Auth ─────────────────────────────────
  static const String authLogin = "/auth/login";
  static const String authSignup = "/auth/signup";
  static const String authForgot = "/auth/forgot";
  static const String authResetPassword = "/auth/reset-password";

  // ─── Onglets shell (bottom nav) ───────────
  static const String home = "/home";
  static const String lobby = "/lobby";
  static const String leaderboard = "/leaderboard";
  static const String profile = "/profile";

  // ─── Partie — flow principal ──────────────
  // ─── Partie locale — solo vs IA ───────────
  static const String gameLobby = "/game/lobby";
  static const String gameLocal = "/game/local";

  // ─── Partie en ligne ───────────────────────
  static const String gameOnline = "/game/online/:matchId";

  // ─── Lobby — sous-écrans ──────────────────
  static const String lobbyCreate = "/lobby/create";
  static const String lobbyJoin = "/lobby/join/:inviteCode";

  // ─── Apprendre — règles & tutoriels ───────
  static const String learn = "/learn";

  // ─── Profil — sous-écrans ─────────────────
  static const String profileSetup = "/profile/setup";
  static const String profileEdit = "/profile/edit";
  static const String profileChangePassword = "/profile/change-password";
  static const String profileHistory = "/profile/history";

  // ─── Paramètres ───────────────────────────
  static const String settings = "/settings";

  // ─── Deep links (partage externe) ─────────
  /// Schéma custom déclaré dans AndroidManifest.xml — aussi utilisé par les
  /// redirections OAuth Supabase (`magicarre://auth/...`).
  static const String deepLinkScheme = "magicarre";

  /// Lien d'invitation partageable — reconnu par DeepLinkService.
  static String inviteDeepLink(String inviteCode) =>
      "$deepLinkScheme://lobby/join/$inviteCode";

  // ─── Helpers de construction ───────────────
  static String gameOnlinePath(String matchId) => "/game/online/$matchId";
  static String lobbyJoinPath(String inviteCode) => "/lobby/join/$inviteCode";
}
