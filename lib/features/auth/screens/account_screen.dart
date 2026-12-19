import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/firebase_service.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../../core/services/noor_auth_service.dart';
import '../../settings/providers/settings_provider.dart';
import '../../settings/models/noor_personal_profile.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _googleBusy = false;
  bool _deleteBusy = false;
  String? _errorMessage;

  bool get _isBangla => ref.read(settingsProvider).lang == 'bn';

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: NooriText(message)));
  }

  String _errorDetails(Object error) {
    if (error is FirebaseAuthException) {
      final message = error.message?.trim();
      final safeMessage =
          message == null || message.isEmpty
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
            ? 'এই Google অ্যাকাউন্টটি অন্য নূরী অ্যাকাউন্টের সঙ্গে যুক্ত আছে।'
            : 'This Google account is already linked to another Noori account.';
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
      case 'requires-recent-login':
        return bn
            ? 'নিরাপত্তার জন্য Google পরিচয় আবার যাচাই করা প্রয়োজন। আবার চেষ্টা করুন।'
            : 'Google needs to verify your identity again. Please retry.';
      case 'unsupported-provider':
        return bn
            ? 'এই অ্যাকাউন্টটি Google দিয়ে যুক্ত নয়।'
            : 'This account is not linked to Google.';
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
          _isBangla
              ? 'Google অ্যাকাউন্টে প্রবেশ সফল হয়েছে।'
              : 'Google sign-in successful.',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = _authError(error) + _errorDetails(error),
        );
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await NoorAuthService.instance.signOut();
      if (mounted) {
        _showMessage(
          _isBangla ? 'অ্যাকাউন্ট থেকে বের হয়েছেন।' : 'You have signed out.',
        );
      }
    } catch (error) {
      if (mounted)
        setState(
          () => _errorMessage = _authError(error) + _errorDetails(error),
        );
    }
  }

  Future<void> _openDeletionInstructions() async {
    final uri = Uri.parse(
      'https://github.com/azmainchowdhuryy-dev/islamic-app/blob/main/docs/DELETE_ACCOUNT.md',
    );
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        _showMessage(
          _isBangla
              ? 'অ্যাকাউন্ট মুছে ফেলার নির্দেশনা খোলা যায়নি।'
              : 'Unable to open account deletion instructions.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          _isBangla
              ? 'অ্যাকাউন্ট মুছে ফেলার নির্দেশনা খোলা যায়নি।'
              : 'Unable to open account deletion instructions.',
        );
      }
    }
  }

  Future<void> _deleteAccount() async {
    if (_deleteBusy) return;
    final bn = _isBangla;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: NooriText(
              bn ? 'নূরী অ্যাকাউন্ট মুছে ফেলবেন?' : 'Delete Noori account?',
            ),
            content: NooriText(
              bn
                  ? 'আপনার নূরীর Firebase অ্যাকাউন্ট মুছে যাবে। Google দিয়ে আবার পরিচয় যাচাই করতে হবে। ফোনে থাকা বুকমার্ক, তাসবিহ, নামাজের হিসাব, সেটিংস ও ডাউনলোড করা অডিও মুছবে না।'
                  : 'Your Noori Firebase account will be deleted after Google re-verifies your identity. Bookmarks, Tasbih counts, prayer logs, settings and downloaded audio stored on this phone will remain.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: NooriText(bn ? 'ফিরে যান' : 'Cancel'),
              ),
              FilledButton(
                key: const Key('account_delete_confirm'),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  foregroundColor: Theme.of(dialogContext).colorScheme.onError,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: NooriText(bn ? 'অ্যাকাউন্ট মুছুন' : 'Delete account'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _deleteBusy = true;
      _errorMessage = null;
    });
    try {
      await NoorAuthService.instance.deleteAccount();
      if (mounted) {
        _showMessage(
          bn
              ? 'নূরী অ্যাকাউন্ট মুছে ফেলা হয়েছে। ফোনের স্থানীয় ডেটা রয়ে গেছে।'
              : 'Your Noori account was deleted. Local data on this phone remains.',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = _authError(error) + _errorDetails(error),
        );
      }
    } finally {
      if (mounted) setState(() => _deleteBusy = false);
    }
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: NooriText(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
        color: noorGold,
      ),
    ),
  );

  Widget _googleButton({required String label, required bool enabled}) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const Key('account_google_sign_in'),
        onPressed: enabled && !_googleBusy ? _signInWithGoogle : null,
        icon:
            _googleBusy
                ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                : const Icon(Icons.account_circle_outlined),
        label: NooriText(
          _googleBusy
              ? (_isBangla ? 'সংযোগ হচ্ছে...' : 'Connecting...')
              : label,
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: noorGold,
          disabledForegroundColor: const Color(0xFFAFBEB0),
          side: const BorderSide(color: Color(0x99FFD878)),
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
      color: const Color(0xFFD9E8D4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: noorEmerald),
            const SizedBox(width: 10),
            Expanded(
              child: NooriText(
                bn
                    ? 'Google Login চালু করতে Firebase সেটআপ সম্পন্ন করতে হবে। সেটআপ শেষ না হওয়া পর্যন্ত নূরীর অফলাইন ফিচারগুলো ব্যবহার করা যাবে।'
                    : 'Firebase setup is required to enable Google sign-in. Noori’s offline features remain available while setup is pending.',
                style: const TextStyle(color: noorEmerald),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _localDataNotice(bool bn) => NooriText(
    bn
        ? 'এই ফোনের বুকমার্ক, তাসবিহ ও ট্র্যাকার Google অ্যাকাউন্টে সেভ হয় না।'
        : 'Bookmarks, Tasbih and tracker data on this phone are not backed up to your Google Account.',
    key: const Key('account_local_data_notice'),
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  );

  Widget _signedInView(User user) {
    final bn = _isBangla;
    final displayName =
        noorAccountName(user) ?? (bn ? 'নূরী ব্যবহারকারী' : 'Noori user');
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
                  child:
                      user.photoURL?.isNotEmpty == true
                          ? ClipOval(
                            child: Image.network(
                              user.photoURL!,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) =>
                                      const Icon(Icons.person, size: 34),
                            ),
                          )
                          : const Icon(Icons.person, size: 34),
                ),
                const SizedBox(height: 12),
                NooriText(
                  displayName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (user.email?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  NooriText(user.email!),
                ],
                const SizedBox(height: 10),
                NooriText(
                  bn ? 'যুক্ত পদ্ধতি: Google' : 'Connected: Google',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _localDataNotice(bn),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          key: const Key('account_sign_out'),
          onPressed: canUseAuth ? _signOut : null,
          icon: const Icon(Icons.logout_rounded),
          label: NooriText(bn ? 'সাইন আউট' : 'Sign out'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        const SizedBox(height: 8),
        NooriText(
          bn
              ? 'সাইন আউট করলে আপনার ফোনে থাকা বুকমার্ক, তাসবিহ ও সেটিংস মুছে যাবে না।'
              : 'Signing out does not delete bookmarks, Tasbih counts or settings stored on this device.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          key: const Key('account_delete_account'),
          onPressed: canUseAuth && !_deleteBusy ? _deleteAccount : null,
          icon:
              _deleteBusy
                  ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.delete_forever_outlined),
          label: NooriText(
            _deleteBusy
                ? (bn ? 'মুছে ফেলা হচ্ছে...' : 'Deleting...')
                : (bn ? 'নূরী অ্যাকাউন্ট মুছে ফেলুন' : 'Delete Noori account'),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        TextButton(
          key: const Key('account_deletion_help'),
          onPressed: _deleteBusy ? null : _openDeletionInstructions,
          child: NooriText(
            bn
                ? 'অ্যাকাউন্ট মুছে ফেলার অনলাইন নির্দেশনা'
                : 'Online account deletion instructions',
          ),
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
        DecoratedBox(
          decoration: noorPanel(radius: 24, selected: true),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xFF205542),
                  child: Icon(Icons.shield_outlined, color: noorGold, size: 29),
                ),
                const SizedBox(height: 12),
                NooriText(
                  bn ? 'নূরী অ্যাকাউন্টে প্রবেশ করুন' : 'Sign in to Noori',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: noorGold,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                NooriText(
                  bn
                      ? 'অ্যাকাউন্ট ঐচ্ছিক। লগইন ছাড়াও নূরীর মূল ফিচার ব্যবহার করতে পারবেন।'
                      : 'An account is optional. You can use Noori’s core features without signing in.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: noorIvory, height: 1.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _localDataNotice(bn),
        if (!enabled) ...[const SizedBox(height: 14), _configurationNotice()],
        _sectionTitle(bn ? 'Google দিয়ে প্রবেশ করুন' : 'Continue with Google'),
        _googleButton(
          label: bn ? 'Google দিয়ে চালিয়ে যান' : 'Continue with Google',
          enabled: enabled,
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          NooriText(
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
      backgroundColor: noorEmerald,
      appBar: AppBar(
        backgroundColor: noorEmerald,
        foregroundColor: noorIvory,
        title: NooriText(bn ? 'লগইন / অ্যাকাউন্ট' : 'Login / Account'),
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
                  NooriText(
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
                  NooriText(
                    _errorMessage!,
                    key: const Key('account_auth_error'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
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
