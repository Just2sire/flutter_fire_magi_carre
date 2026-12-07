import "dart:convert";

import "package:shared_preferences/shared_preferences.dart";

import "../models/user_profile_model.dart";

class AuthLocalDataSource {
  const AuthLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const _userIdKey = "auth_user_id";
  static const _usernameKey = "auth_username";
  static const _onboardingKey = "auth_onboarding_completed";
  static const _profileKey = "auth_profile_json";

  /// Mémorise le dernier profil connu — sert de repli au démarrage hors-ligne.
  Future<void> saveProfile(UserProfileModel profile) {
    return _prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  /// Dernier profil mémorisé pour [userId], ou null (absent, périmé, corrompu).
  UserProfileModel? getCachedProfile(String userId) {
    final raw = _prefs.getString(_profileKey);
    if (raw == null) return null;
    try {
      final profile = UserProfileModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      return profile.id == userId ? profile : null;
    } on Object {
      return null;
    }
  }

  Future<void> saveSession({
    required String userId,
    required String username,
    required bool onboardingCompleted,
  }) async {
    await Future.wait([
      _prefs.setString(_userIdKey, userId),
      _prefs.setString(_usernameKey, username),
      _prefs.setBool(_onboardingKey, onboardingCompleted),
    ]);
  }

  String? getUserId() => _prefs.getString(_userIdKey);

  String? getUsername() => _prefs.getString(_usernameKey);

  bool isOnboardingCompleted() => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingCompleted(bool completed) async {
    await _prefs.setBool(_onboardingKey, completed);
  }

  Future<void> clearSession() async {
    await Future.wait([
      _prefs.remove(_userIdKey),
      _prefs.remove(_usernameKey),
      _prefs.remove(_onboardingKey),
      _prefs.remove(_profileKey),
    ]);
  }

  bool hasSession() => _prefs.containsKey(_userIdKey);
}
