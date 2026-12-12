import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../domain/models/media_item.dart';

class CloudUserData {
  const CloudUserData({
    this.profile,
    this.watchlist,
    this.likedIds,
    this.continueWatching,
    this.seriesResume,
  });

  final UserProfile? profile;
  final List<MediaItem>? watchlist;
  final Set<String>? likedIds;
  final WatchProgress? continueWatching;
  final Map<String, SeriesResumeState>? seriesResume;
}

/// Firebase Auth (Email/Password + Email Verification + Google Sign-In)
/// and Cloud Firestore sync layer.
class FirebaseSyncService {
  bool _enabled = false;
  bool get isEnabled => _enabled;

  Future<void> tryInitialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _enabled = true;
    } catch (e) {
      debugPrint(
        '[FirebaseSyncService] Local mode active (Firebase not configured): $e',
      );
      _enabled = false;
    }
  }

  String? get currentUid =>
      _enabled ? FirebaseAuth.instance.currentUser?.uid : null;

  bool get isEmailVerified {
    if (!_enabled) return true;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return false;
    // Google-authenticated accounts are already verified
    final isGoogle = u.providerData.any((p) => p.providerId == 'google.com');
    return isGoogle || u.emailVerified;
  }

  UserProfile? get currentUserProfile {
    if (!_enabled) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final email = user.email ?? 'kullanici@movieplus.app';
    final name =
        (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : email.split('@').first;
    return UserProfile(name: name, email: email, isPremium: true);
  }

  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      return UserProfile(
        name: (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : email.split('@').first,
        email: user.email ?? email.trim(),
        isPremium: true,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    }
  }

  Future<UserProfile> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      final cleanName = (displayName != null && displayName.trim().isNotEmpty)
          ? displayName.trim()
          : email.split('@').first;
      await user.updateDisplayName(cleanName);
      if (!user.emailVerified) {
        try {
          await user.sendEmailVerification();
        } catch (e) {
          debugPrint('[FirebaseSyncService] sendEmailVerification err: $e');
        }
      }
      final profile = UserProfile(
        name: cleanName,
        email: user.email ?? email.trim(),
        isPremium: true,
      );
      await saveUserDocument(profile: profile);
      return profile;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    }
  }

  Future<UserProfile> signInWithGoogle() async {
    if (!_enabled) {
      throw Exception('Google ile giriş için Firebase yapılandırması gerekli.');
    }
    try {
      final googleSignIn = GoogleSignIn(scopes: const ['email', 'profile']);
      final account = await googleSignIn.signIn();
      if (account == null) {
        throw Exception('Google ile giriş iptal edildi.');
      }
      final auth = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: auth.accessToken,
        idToken: auth.idToken,
      );
      final userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCred.user!;
      final name = (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : (account.displayName ?? user.email?.split('@').first ?? 'Movie+ Üyesi');
      final profile = UserProfile(
        name: name,
        email: user.email ?? account.email,
        isPremium: true,
      );
      await saveUserDocument(profile: profile);
      return profile;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg.contains('ApiException: 10') || msg.contains('sign_in_failed')) {
        throw Exception(
          'Google girişi için Firebase Console üzerinden Google sağlayıcısını ve SHA-1 anahtarını etkinleştirin.',
        );
      }
      throw Exception(msg);
    }
  }

  Future<void> sendEmailVerification() async {
    if (!_enabled) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    }
  }

  Future<bool> reloadAndCheckVerified() async {
    if (!_enabled) return true;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    await user.reload();
    return isEmailVerified;
  }

  Future<void> updateDisplayName(String name) async {
    if (!_enabled) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await user.updateDisplayName(name.trim());
    }
  }

  Future<void> sendPasswordReset(String email) async {
    if (!_enabled) return;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    }
  }

  Future<void> signOut() async {
    if (!_enabled) return;
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
  }

  Future<CloudUserData?> loadUserDocument() async {
    final uid = currentUid;
    if (!_enabled || uid == null) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final data = snap.data();
      if (data == null) return null;

      UserProfile? profile;
      if (data['profile'] is Map<String, dynamic>) {
        profile = UserProfile.fromJson(data['profile'] as Map<String, dynamic>);
      }

      List<MediaItem>? watchlist;
      if (data['watchlist'] is List) {
        watchlist = (data['watchlist'] as List)
            .whereType<Map<String, dynamic>>()
            .map(MediaItem.fromJson)
            .toList();
      }

      Set<String>? likedIds;
      if (data['likedIds'] is List) {
        likedIds = (data['likedIds'] as List).map((e) => e.toString()).toSet();
      }

      WatchProgress? progress;
      if (data['continueWatching'] is Map<String, dynamic>) {
        progress = WatchProgress.fromJson(
          data['continueWatching'] as Map<String, dynamic>,
        );
      }

      Map<String, SeriesResumeState>? seriesResume;
      if (data['seriesResume'] is Map<String, dynamic>) {
        seriesResume = {};
        (data['seriesResume'] as Map<String, dynamic>).forEach((k, v) {
          if (v is Map<String, dynamic>) {
            seriesResume![k] = SeriesResumeState.fromJson(v);
          }
        });
      }

      return CloudUserData(
        profile: profile,
        watchlist: watchlist,
        likedIds: likedIds,
        continueWatching: progress,
        seriesResume: seriesResume,
      );
    } catch (e) {
      debugPrint('[FirebaseSyncService] Firestore read error: $e');
      return null;
    }
  }

  Future<void> saveUserDocument({
    UserProfile? profile,
    List<MediaItem>? watchlist,
    Set<String>? likedIds,
    WatchProgress? continueWatching,
    Map<String, SeriesResumeState>? seriesResume,
  }) async {
    final uid = currentUid;
    if (!_enabled || uid == null) return;
    try {
      final payload = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
        if (profile != null) 'profile': profile.toJson(),
        if (watchlist != null)
          'watchlist': watchlist.map((e) => e.toJson()).toList(),
        if (likedIds != null) 'likedIds': likedIds.toList(),
        if (continueWatching != null)
          'continueWatching': continueWatching.toJson(),
        if (seriesResume != null)
          'seriesResume': seriesResume.map((k, v) => MapEntry(k, v.toJson())),
      };
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(payload, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirebaseSyncService] Firestore write error: $e');
    }
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Geçersiz e-posta adresi.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-posta veya şifre hatalı.';
      case 'email-already-in-use':
        return 'Bu e-posta adresi zaten kayıtlı. Lütfen giriş yapın.';
      case 'weak-password':
        return 'Şifre en az 6 karakter olmalıdır.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.';
      case 'network-request-failed':
        return 'İnternet bağlantısı kurulamadı.';
      default:
        return 'Giriş işlemi başarısız oldu ($code).';
    }
  }
}
