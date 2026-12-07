import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:riverpod_annotation/riverpod_annotation.dart";
import "package:supabase_flutter/supabase_flutter.dart";

part "supabase_provider.g.dart";

/// Expose le client Supabase en tant que singleton dans l'arbre de providers.
/// Toutes les datasources qui ont besoin d'accéder à Supabase passent
/// par ce provider.
@Riverpod(keepAlive: true)
SupabaseClient supabaseClient(Ref ref) {
  return Supabase.instance.client;
}

/// Indique si Supabase a pu s'initialiser au démarrage.
/// Surchargé dans ProviderScope depuis main.dart.
/// False = mode dégradé (projet en pause, pas de réseau au boot).
final supabaseAvailableProvider = Provider<bool>((_) => true);
