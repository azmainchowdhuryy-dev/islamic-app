import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/services/firebase_service.dart';
import '../../../core/services/noor_auth_service.dart';
import '../../settings/providers/settings_provider.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _googleBusy = false;
  String? _errorMessage;

  bool get _isBangla => ref.read(settingsProvider).lang == 'bn';

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorDetails(Object error) {
    if (error is FirebaseAuthException) {
      final message = error.message?.trim();
      final safeMessage = message == null || message.isEmpty
          ? null
          : (message.length > 240 ? message.substring(0, 240) : message);
      return '\n\nDiagnostic code: ${error.code}'
          '${safeMessage == null ? '' : '\nFirebase message: $safeMessage'}';
    }
    return '\n\nDiagnostic type: ${error.runtimeType}';
  }

  String _authError(Object error) {
    final code = error is FirebaseAuthException ? error.code : '';
    final bn = _isBangla;
    switch (code) {
      case 'account-exists-with-different-credential':
      case 'credential-already-in-use':
        return bn
            ? 'এই Google অ্যাকাউন্টটি অন্য Noor অ্যাকাউন্টের সঙ্গে যুক্ত আছে।'
            : 'This Google account is already linked to another Noor account.';
      case 'provider-already-linked':
        return bn
            ? 'Google অ্যাকাউন্টটি আগে থেকেই যুক্ত আছে।'
            : 'A Google account is already connected.';
      case 'operation-not-allowed':
        return bn
            ? 'Firebase Console-এ Google Sign-In চালু করুন।'
            : 'Enable Google Sign-In in Firebase Console.';
      case 'network-request-failed':
        return bn
            ? 'ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।'
            : 'Check your internet connection and try again.';
      case 'google-id-token-missing':
        return bn
            ? 'Google থেকে পরিচয় যাচাইয়ের তথ্য পাওয়া যায়নি। Firebase সেটিংস পরীক্ষা করুন।'
            : 'Google did not return an ID token. Check Firebase setup.';
      default:
        if (error is StateError) {
          return bn
              ? 'Firebase সেটআপ এখনো সম্পন্ন হয়নি।'
              : 'Firebase setup is not complete yet.';
        }
        return bn
            ? 'Google দিয়ে প্রবেশ করা যায়নি। সেটিংস পরীক্ষা করে আবার চেষ্টা করুন।'
            : 'Google sign-in failed. Check the setup and try again.';
    }
  }

  Future<void> _signInWithGoogle() async {
    if (!NoorAuthService.instance.isAvailable || _googleBusy) return;
    setState(() {
      _googleBusy = true;
      _errorMessage = null;
    });
    try {
      await NoorAuthService.instance.signInWithGoogle();
      if (mounted) {
        _showMessage(
          _isBangla ? 'Google অ্যাকাউন্টে প্রবেশ সফল হয়েছে।' : 'Google sign-in successful.',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = _authError(error) + _errorDetails(error));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await NoorAuthService.instance.signOut();
      if (mounted) {
        _showMessage(_isBangla ? 'অ্যাকাউন্ট থেকে বের হয়েছেন।' : 'You have signed out.');
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _authError(error) + _errorDetails(error));
    }
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
      );

  Widget _googleButton({
    required String label,
    required bool enabled,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const Key('account_google_sign_in'),
        onPressed: enabled && !_googleBusy ? _signInWithGoogle : null,
        icon: _googleBusy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.account_circle_outlined),
        label: Text(_googleBusy
            ? (_isBangla ? 'সংযোগ হচ্ছে...' : 'Connecting...')
            : label),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _configurationNotice() {
    final bn = _isBangla;
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                bn
                    ? 'Google Login চালু করতে Firebase সেটআপ সম্পন্ন করতে হবে। সেটআপ শেষ না হওয়া পর্যন্ত Noor-এর অফলাইন ফিচারগুলো ব্যবহার করা যাবে।'
                    : 'Firebase setup is required to enable Google sign-in. Noor’s offline features remain available while setup is pending.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _signedInView(User user) {
    final bn = _isBangla;
    final displayName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (bn ? 'Noor ব্যবহারকারী' : 'Noor user');
    final canUseAuth = NoorFirebase.isInitialized;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  child: user.photoURL?.isNotEmpty == true
                      ? ClipOval(
                          child: Image.network(
                            user.photoURL!,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.person, size: 34),
                          ),
                        )
                      : const Icon(Icons.person, size: 34),
                ),
                const SizedBox(height: 12),
                Text(
                  displayName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                if (user.email?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(user.email!),
                ],
                const SizedBox(height: 10),
                Text(
                  bn ? 'যুক্ত পদ্ধতি: Google' : 'Connected: Google',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          key: const Key('account_sign_out'),
          onPressed: canUseAuth ? _signOut : null,
          icon: const Icon(Icons.logout_rounded),
          label: Text(bn ? 'সাইন আউট' : 'Sign out'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          bn
              ? 'সাইন আউট করলে আপনার ফোনে থাকা বুকমার্ক, তাসবিহ ও সেটিংস মুছে যাবে না।'
              : 'Signing out does not delete bookmarks, Tasbih counts or settings stored on this device.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _signedOutView() {
    final bn = _isBangla;
    final enabled = NoorAuthService.instance.isAvailable;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Icon(
          Icons.account_circle_outlined,
          size: 64,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          bn ? 'Noor অ্যাকাউন্টে প্রবেশ করুন' : 'Sign in to Noor',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          bn
              ? 'অ্যাকাউন্ট ঐচ্ছিক। Login ছাড়াও Noor-এর মূল ফিচার ব্যবহার করতে পারবেন।'
              : 'An account is optional. You can use Noor’s core features without signing in.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (!enabled) ...[
          const SizedBox(height: 14),
          _configurationNotice(),
        ],
        _sectionTitle(bn ? 'Google দিয়ে প্রবেশ করুন' : 'Continue with Google'),
        _googleButton(
          label: bn ? 'Google দিয়ে চালিয়ে যান' : 'Continue with Google',
          enabled: enabled,
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            key: const Key('account_auth_error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bn = ref.watch(settingsProvider).lang == 'bn';
    return Scaffold(
      appBar: AppBar(
        title: Text(bn ? 'লগইন / অ্যাকাউন্ট' : 'Login / Account'),
      ),
      body: SafeArea(
        child: StreamBuilder<User?>(
          stream: NoorAuthService.instance.authStateChanges,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                if (snapshot.hasError)
                  Text(
                    bn
                        ? 'অ্যাকাউন্টের তথ্য পাওয়া যায়নি। আবার চেষ্টা করুন।'
                        : 'Unable to load account information. Please try again.',
                  )
                else if (snapshot.data != null)
                  _signedInView(snapshot.data!)
                else
                  _signedOutView(),
                if (_errorMessage != null && snapshot.data != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    key: const Key('account_auth_error'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
