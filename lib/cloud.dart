import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Only the dedicated Android registration is permitted to open a session.
class LibraryCloud {
  static const project = 'ump-library-1a356';
  static const databaseUrl =
      'https://ump-library-1a356-default-rtdb.europe-west1.firebasedatabase.app';
  static const appId = '1:340777640835:android:d058c41c9f4990ad7f8cb6';
  static bool ready = false;
  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final app = await Firebase.initializeApp();
      if (app.options.projectId != project ||
          app.options.appId != appId ||
          app.options.databaseURL != databaseUrl) {
        return;
      }
      FirebaseAuth.instance.setLanguageCode('fr').ignore();
      ready = true;
    } catch (_) {
      // A checkout without the local Android config remains usable offline.
      ready = false;
    }
  }

  static String? get uid =>
      ready ? FirebaseAuth.instance.currentUser?.uid : null;
  static Future<void> signOut() async {
    if (ready) await FirebaseAuth.instance.signOut();
  }

  static Future<String> authenticate(
    String email,
    String password,
    bool register,
  ) async {
    if (!ready) throw StateError('Firebase unavailable');
    final auth = FirebaseAuth.instance;
    final result = register
        ? await auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          )
        : await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
    return result.user!.uid;
  }

  static Future<void> reset(String email) =>
      FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
  static String message(Object e) {
    if (e is FirebaseException) {
      return switch (e.code) {
        'email-already-in-use' => 'Adresse déjà inscrite. Connectez-vous.',
        'invalid-email' => 'Adresse e-mail invalide.',
        'weak-password' => 'Choisissez un mot de passe plus robuste.',
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' => 'Adresse ou mot de passe incorrect.',
        'too-many-requests' => 'Trop de tentatives. Réessayez plus tard.',
        'permission-denied' => 'Accès refusé. Reconnectez-vous.',
        _ => 'Service indisponible. Vérifiez votre connexion et réessayez.',
      };
    }
    return 'Synchronisation impossible. Vos données locales sont conservées.';
  }

  static DocumentReference<Map<String, dynamic>> profile(String owner) {
    if (uid != owner) throw StateError('Session changed');
    return FirebaseFirestore.instance.collection('users').doc(owner);
  }

  static Future<Map<String, dynamic>?> load(String owner) async {
    final snapshot = await profile(owner)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    if (!snapshot.exists) return null;
    final data = snapshot.data()!;
    if (data['schema'] != 1) throw const FormatException();
    final payload = jsonDecode(data['payload']) as Map<String, dynamic>;
    if (payload['name'] is! String || payload['handle'] is! String) {
      throw const FormatException();
    }
    return payload;
  }

  static Future<void> upload(String owner, Map<String, dynamic> state) async {
    final payload = jsonEncode(state);
    if (utf8.encode(payload).length > 700000) {
      throw StateError('Profile too large');
    }
    await profile(owner).set({
      'schema': 1,
      'payload': payload,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
