import "dart:async";
import "dart:io";
import "dart:typed_data";

import "package:google_sign_in/google_sign_in.dart";
import "package:supabase_flutter/supabase_flutter.dart" as sb;

import "../../../../core/configs/logger.dart";
import "../../../../shared/data/services/http_service/either.dart";
import "../../../../shared/domain/failures/auth_failure.dart";
import "../../../../shared/domain/failures/failure.dart";
import "../../../../shared/domain/failures/network_failure.dart";
import "../../../../shared/domain/failures/server_failure.dart";
import "../../domain/entities/auth_event.dart";
import "../../domain/entities/user_profile.dart";
import "../../domain/repositories/auth_repository.dart";
import "../datasources/auth_local_datasource.dart";
import "../datasources/auth_remote_datasource.dart";

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
  });

  final AuthRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, UserProfile>> signup(
    String email,
    String password, {
    String? username,
  }) async {
    try {
      final finalUsername = (username?.trim().isEmpty ?? true)
          ? _generateDefaultUsername()
          : username!;

      final profile = await _remoteDataSource.signup(
        email: email,
        password: password,
        username: finalUsername,
      );

      await _localDataSource.saveSession(
        userId: profile.id,
        username: profile.username,
        onboardingCompleted: profile.onboardingCompleted,
      );
      await _localDataSource.saveProfile(profile);

      return Right(profile);
    } on sb.AuthException catch (e) {
      return Left(InvalidCredentialsFailure(message: e.message));
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> login(
    String email,
    String password,
  ) async {
    try {
      final profile = await _remoteDataSource.login(
        email: email,
        password: password,
      );

      await _localDataSource.saveSession(
        userId: profile.id,
        username: profile.username,
        onboardingCompleted: profile.onboardingCompleted,
      );
      await _localDataSource.saveProfile(profile);

      return Right(profile);
    } on sb.AuthException catch (e) {
      return Left(InvalidCredentialsFailure(message: e.message));
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _remoteDataSource.logout();
    } on Exception catch (e) {
      // Même si le serveur est injoignable, on déconnecte localement.
      Log.w("Déconnexion distante échouée ($e), déconnexion locale");
    }
    await _localDataSource.clearSession();
    return const Right(null);
  }

  Failure _failureFrom(Object error) {
    final isNetworkError =
        error is SocketException ||
        error is TimeoutException ||
        error is sb.AuthRetryableFetchException;
    return isNetworkError
        ? NetworkFailure(message: error.toString(), cause: error)
        : ServerFailure(message: error.toString(), cause: error);
  }

  @override
  Future<Either<Failure, void>> signInWithOAuth(AuthProvider provider) async {
    try {
      await _remoteDataSource.signInWithOAuth(provider);
      return const Right(null);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const Left(GoogleSignInCancelledFailure());
      }
      return Left(ServerFailure(message: e.description ?? e.toString()));
    } on sb.AuthException catch (e) {
      Log.e(
        "signInWithOAuth($provider) rejeté par Supabase : "
        "${e.message} (code: ${e.code}, status: ${e.statusCode})",
      );
      if (e.message.contains("cancelled")) {
        return const Left(OAuthCancelledFailure());
      }
      return Left(InvalidCredentialsFailure(message: e.message));
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> completeOAuthSignIn({
    String? username,
  }) async {
    try {
      final finalUsername = (username?.trim().isEmpty ?? true)
          ? _generateDefaultUsername()
          : username!;

      final profile = await _remoteDataSource.completeOAuthSignIn(
        username: finalUsername,
      );

      await _localDataSource.saveSession(
        userId: profile.id,
        username: profile.username,
        onboardingCompleted: profile.onboardingCompleted,
      );
      await _localDataSource.saveProfile(profile);

      return Right(profile);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> fetchCurrentProfile() async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) {
        return const Left(UserNotFoundFailure());
      }
      try {
        final profile = await _remoteDataSource
            .fetchProfile(userId: userId)
            .timeout(_profileFetchTimeout);
        await _localDataSource.saveProfile(profile);
        return Right(profile);
      } on sb.AuthException {
        rethrow;
      } on Exception catch (e) {
        // Hors-ligne / réseau instable : la session locale reste valide, on
        // reprend le dernier profil connu plutôt que de déconnecter.
        final cached = _localDataSource.getCachedProfile(userId);
        if (cached != null) {
          Log.w("Profil indisponible ($e), utilisation du cache local");
          return Right(cached);
        }
        rethrow;
      }
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  static const _profileFetchTimeout = Duration(seconds: 8);

  @override
  Future<Either<Failure, UserProfile>> completeOnboarding() async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) {
        return const Left(UserNotFoundFailure());
      }

      final profile = await _remoteDataSource.completeOnboarding(
        userId: userId,
      );

      await _localDataSource.setOnboardingCompleted(true);

      return Right(profile);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, void>> resetPassword(String email) async {
    try {
      await _remoteDataSource.resetPassword(email);
      return const Right(null);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, void>> updatePassword(String newPassword) async {
    try {
      await _remoteDataSource.updatePassword(newPassword);
      return const Right(null);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> updateBio(String bio) async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) return const Left(UserNotFoundFailure());

      final profile = await _remoteDataSource.updateBio(
        userId: userId,
        bio: bio,
      );
      return Right(profile);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> updateUsername(String username) async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) return const Left(UserNotFoundFailure());

      final profile = await _remoteDataSource.updateUsername(
        userId: userId,
        username: username,
      );
      return Right(profile);
    } on sb.PostgrestException catch (e) {
      if (e.code == "23505") return const Left(UsernameTakenFailure());
      return Left(ServerFailure(message: e.message));
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> updateAvatarUrl(String url) async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) return const Left(UserNotFoundFailure());

      final profile = await _remoteDataSource.updateAvatarUrl(
        userId: userId,
        url: url,
      );
      return Right(profile);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> uploadAvatar(
    Uint8List bytes,
    String fileExtension,
  ) async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) return const Left(UserNotFoundFailure());

      final publicUrl = await _remoteDataSource.uploadAvatarImage(
        userId: userId,
        bytes: bytes,
        fileExtension: fileExtension,
      );
      final profile = await _remoteDataSource.updateAvatarUrl(
        userId: userId,
        url: publicUrl,
      );
      return Right(profile);
    } on sb.StorageException catch (e) {
      return Left(ServerFailure(message: e.message));
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, void>> addFriend(String friendId) async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) return const Left(UserNotFoundFailure());

      await _remoteDataSource.addFriend(userId: userId, friendId: friendId);
      return const Right(null);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Future<Either<Failure, void>> removeFriend(String friendId) async {
    try {
      final userId = _remoteDataSource.getCurrentUserId();
      if (userId == null) return const Left(UserNotFoundFailure());

      await _remoteDataSource.removeFriend(userId: userId, friendId: friendId);
      return const Right(null);
    } on Exception catch (e) {
      return Left(_failureFrom(e));
    }
  }

  @override
  Stream<AuthEvent> watchAuthState() {
    return _remoteDataSource.watchAuthState().map((supabaseState) {
      return switch (supabaseState.event) {
        sb.AuthChangeEvent.initialSession => AuthEvent.initialSession,
        sb.AuthChangeEvent.signedIn => AuthEvent.signedIn,
        sb.AuthChangeEvent.signedOut => AuthEvent.signedOut,
        sb.AuthChangeEvent.tokenRefreshed => AuthEvent.tokenRefreshed,
        sb.AuthChangeEvent.passwordRecovery => AuthEvent.passwordRecovery,
        sb.AuthChangeEvent.userUpdated => AuthEvent.userUpdated,
        _ => AuthEvent.signedOut,
      };
    });
  }

  String _generateDefaultUsername() {
    final random = DateTime.now().millisecondsSinceEpoch % 999999;
    return "Aloba_${random.toString().padLeft(6, "0")}";
  }
}
