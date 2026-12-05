import 'package:material_ui/material_ui.dart';
import 'package:flutter/material.dart' as flutter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:country_picker/country_picker.dart';

import '../../../core/services/firebase_service.dart';
import '../../../core/services/noor_auth_service.dart';
import '../../settings/providers/settings_provider.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  String? _verificationId;
  String? _errorMessage;
  int? _resendToken;
  bool _sendingCode = false;
  bool _verifyingCode = false;
  bool _googleBusy = false;
  bool _phoneConsent = false;
  Country _selectedCountry = Country.parse('BD');

  bool get _isBangla => ref.read(settingsProvider).lang == 'bn';

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorDetails(Object error) {
    // Show safe diagnostic metadata only. Never display credentials, OTPs or tokens.
    if (error is FirebaseAuthException) {
      final message = error.message?.trim();
      final safeMessage = message == null || message.isEmpty
          ? null
          : (message.length > 240 ? message.substring(0, 240) : message);
      return '\n\nDiagnostic code: ${error.code}'
          '${safeMessage == null ? '' : '\nFirebase message: $safeMessage'}';
    }

    final details = error.toString();
    final safeDetails = details.length > 240
        ? details.substring(0, 240)
        : details;
    return '\n\nDiagnostic type: ${error.runtimeType}'
        '\nDiagnostic details: $safeDetails';
  }

  String _authError(Object error) {
    final code = error is FirebaseAuthException ? error.code : '';
    final bn = _isBangla;
    switch (code) {
      case 'invalid-phone-number':
        return bn ? 'মোবাইল নম্বরটি সঠিক নয়।' : 'The phone number is invalid.';
      case 'too-many-requests':
        return bn
            ? 'অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।'
            : 'Too many attempts. Please try again later.';
      case 'quota-exceeded':
        return bn
            ? 'আজকের SMS সীমা শেষ হয়েছে। পরে আবার চেষ্টা করুন।'
            : 'The SMS quota has been reached. Try again later.';
      case 'invalid-verification-code':
        return bn ? 'OTP কোডটি সঠিক নয়।' : 'The OTP code is incorrect.';
      case 'session-expired':
        return bn
            ? 'OTP-এর মেয়াদ শেষ হয়েছে। নতুন কোড নিন।'
            : 'The OTP has expired. Request a new code.';
      case 'credential-already-in-use':
      case 'account-exists-with-different-credential':
        return bn
            ? 'এই তথ্য দিয়ে আগে থেকেই অন্য অ্যাকাউন্ট আছে। সেই পদ্ধতিতে প্রবেশ করে অ্যাকাউন্ট যুক্ত করুন।'
            : 'This credential belongs to another account. Sign in with that method first.';
      case 'provider-already-linked':
        return bn
            ? 'এই সাইন-ইন পদ্ধতিটি আগে থেকেই যুক্ত আছে।'
            : 'This sign-in method is already linked.';
      case 'operation-not-allowed':
        return bn
            ? 'Firebase Console-এ এই সাইন-ইন পদ্ধতিটি এখনো চালু হয়নি।'
            : 'This sign-in method is not enabled in Firebase yet.';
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
            ? 'প্রবেশ করা যায়নি। সেটিংস পরীক্ষা করে আবার চেষ্টা করুন।'
            : 'Sign-in failed. Check the setup and try again.';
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
          _isBangla ? 'Google অ্যাকাউন্ট যুক্ত হয়েছে।' : 'Google account connected.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _authError(error) + _errorDetails(error));
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  void _selectCountry() {
    final theme = Theme.of(context);
    final bn = _isBangla;
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      favorite: const ['BD'],
      countryListTheme: CountryListThemeData(
        flagSize: 26,
        backgroundColor: theme.colorScheme.surface,
        textStyle: theme.textTheme.bodyLarge ?? const TextStyle(),
        bottomSheetHeight: 560,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
        inputDecoration: flutter.InputDecoration(
          labelText: bn ? 'দেশ খুঁজুন' : 'Search country',
          hintText: bn ? 'দেশের নাম বা কোড লিখুন' : 'Enter a country name or code',
          prefixIcon: const flutter.Icon(flutter.Icons.search_rounded),
          border: flutter.OutlineInputBorder(
            borderRadius: flutter.BorderRadius.circular(14),
          ),
        ),
      ),
      onSelect: (country) {
        if (!mounted) return;
        setState(() {
          _selectedCountry = country;
          _errorMessage = null;
        });
      },
    );
  }

  Widget _countrySelector({required bool enabled}) {
    final bn = _isBangla;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          bn ? 'দেশ / অঞ্চল' : 'Country / region',
          style: theme.textTheme.labelLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const Key('account_country_picker'),
            onTap: enabled ? _selectCountry : null,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              constraints: const BoxConstraints(minHeight: 62),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: scheme.outlineVariant),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Text(
                    _selectedCountry.flagEmoji,
                    style: const TextStyle(fontSize: 25),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedCountry.name,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          bn
                              ? 'ফোন কোড +${_selectedCountry.phoneCode}'
                              : 'Calling code +${_selectedCountry.phoneCode}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '+${_selectedCountry.phoneCode}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(Icons.expand_more_rounded, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _sendOtp({bool resend = false}) async {
    if (!NoorAuthService.instance.isAvailable || _sendingCode) return;
    late final String phoneNumber;
    try {
      phoneNumber = normalizeNoorPhoneNumber(
        _phoneController.text,
        countryCode: _selectedCountry.countryCode,
      );
    } on FormatException {
      setState(() {
        _errorMessage = _isBangla
            ? 'নির্বাচিত দেশের সঠিক মোবাইল নম্বর লিখুন। কান্ট্রি কোড স্বয়ংক্রিয়ভাবে যোগ হবে।'
            : 'Enter a valid national phone number for the selected country. The country code is added automatically.';
      });
      return;
    }

    setState(() {
      _sendingCode = true;
      _errorMessage = null;
    });

    try {
      await NoorAuthService.instance.sendPhoneCode(
        phoneNumber: phoneNumber,
        forceResendingToken: resend ? _resendToken : null,
        onCodeSent: (verificationId, resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _sendingCode = false;
            _otpController.clear();
          });
          _showMessage(
            _isBangla
                ? 'OTP পাঠানো হয়েছে। SMS দেখে কোড লিখুন।'
                : 'OTP sent. Enter the code from your SMS.',
          );
        },
        onVerificationFailed: (error) {
          if (!mounted) return;
          setState(() {
            _sendingCode = false;
            _errorMessage = _authError(error) + _errorDetails(error);
          });
        },
        onVerificationCompleted: (_) async {
          if (!mounted) return;
          setState(() {
            _sendingCode = false;
            _verificationId = null;
            _otpController.clear();
          });
          _showMessage(
            _isBangla ? 'মোবাইল নম্বর যাচাই সম্পন্ন হয়েছে।' : 'Phone verified successfully.',
          );
        },
        onCodeAutoRetrievalTimeout: (verificationId) {
          if (!mounted) return;
          setState(() => _verificationId = verificationId);
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _sendingCode = false;
          _errorMessage = _authError(error) + _errorDetails(error);
        });
      }
    } finally {
      if (mounted && _verificationId == null) {
        setState(() => _sendingCode = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    final verificationId = _verificationId;
    final code = _otpController.text.trim();
    if (verificationId == null || _verifyingCode) return;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() {
        _errorMessage = _isBangla
            ? '৬ সংখ্যার OTP কোড লিখুন।'
            : 'Enter the 6-digit OTP code.';
      });
      return;
    }

    setState(() {
      _verifyingCode = true;
      _errorMessage = null;
    });
    try {
      await NoorAuthService.instance.confirmPhoneCode(
        verificationId: verificationId,
        smsCode: code,
      );
      if (mounted) {
        setState(() {
          _verificationId = null;
          _otpController.clear();
        });
        _showMessage(
          _isBangla ? 'মোবাইল নম্বর যাচাই সম্পন্ন হয়েছে।' : 'Phone verified successfully.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _authError(error) + _errorDetails(error));
    } finally {
      if (mounted) setState(() => _verifyingCode = false);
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

  Widget _phoneSection({
    required bool enabled,
    required bool isLinking,
  }) {
    final bn = _isBangla;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          key: const Key('account_phone_consent'),
          value: _phoneConsent,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: enabled && _verificationId == null
              ? (value) => setState(() => _phoneConsent = value ?? false)
              : null,
          title: Text(
            bn
                ? 'মোবাইল নম্বর যাচাই ও অপব্যবহার প্রতিরোধে Google/Firebase-কে নম্বর ব্যবহারের সম্মতি দিচ্ছি। SMS পাঠানো হতে পারে এবং অপারেটরের চার্জ প্রযোজ্য হতে পারে।'
                : 'I agree to let Google/Firebase use my number for verification and abuse prevention. An SMS may be sent and carrier charges may apply.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        if (_verificationId == null) ...[
          _countrySelector(
            enabled: enabled && !_sendingCode,
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          key: const Key('account_phone_field'),
          controller: _phoneController,
          enabled: enabled && !_sendingCode && _verificationId == null,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: InputDecoration(
            labelText: bn ? 'মোবাইল নম্বর' : 'Mobile number',
            hintText: _selectedCountry.example,
            prefixText: '+${_selectedCountry.phoneCode} ',
            prefixStyle: theme.textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
            prefixIcon: const Icon(Icons.phone_android_rounded),
            helperText: bn
                ? 'কান্ট্রি কোড বাদ দিয়ে স্থানীয় নম্বর লিখুন। কোডটি স্বয়ংক্রিয়ভাবে যোগ হবে।'
                : 'Enter the national number only. The selected country code is added automatically.',
          ),
        ),
        const SizedBox(height: 10),
        if (_verificationId == null)
          FilledButton.icon(
            key: const Key('account_send_otp'),
            onPressed: enabled && _phoneConsent && !_sendingCode ? _sendOtp : null,
            icon: _sendingCode
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.sms_outlined),
            label: Text(_sendingCode
                ? (bn ? 'পাঠানো হচ্ছে...' : 'Sending...')
                : (isLinking
                    ? (bn ? 'নম্বর যুক্ত করুন' : 'Link phone number')
                    : (bn ? 'OTP পাঠান' : 'Send OTP'))),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          )
        else ...[
          TextField(
            key: const Key('account_otp_field'),
            controller: _otpController,
            enabled: enabled && !_verifyingCode,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: InputDecoration(
              labelText: bn ? '৬ সংখ্যার OTP' : '6-digit OTP',
              prefixIcon: const Icon(Icons.password_rounded),
              counterText: '',
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            key: const Key('account_verify_otp'),
            onPressed: enabled && !_verifyingCode ? _verifyOtp : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(_verifyingCode
                ? (bn ? 'যাচাই হচ্ছে...' : 'Verifying...')
                : (bn ? 'OTP যাচাই করুন' : 'Verify OTP')),
          ),
          TextButton(
            key: const Key('account_resend_otp'),
            onPressed: enabled && _phoneConsent && !_sendingCode ? () => _sendOtp(resend: true) : null,
            child: Text(bn ? 'আবার OTP পাঠান' : 'Resend OTP'),
          ),
          TextButton(
            onPressed: () => setState(() {
              _verificationId = null;
              _resendToken = null;
              _otpController.clear();
              _errorMessage = null;
            }),
            child: Text(bn ? 'নম্বর পরিবর্তন করুন' : 'Change phone number'),
          ),
        ],
      ],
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
                    ? 'Google ও OTP Login চালু করতে Firebase সেটআপ সম্পন্ন করতে হবে। সেটআপ শেষ না হওয়া পর্যন্ত Noor-এর অফলাইন ফিচারগুলো স্বাভাবিকভাবে ব্যবহার করা যাবে।'
                    : 'Firebase setup is required to enable Google and OTP sign-in. Noor’s offline features remain available while setup is pending.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _signedInView(User user) {
    final bn = _isBangla;
    final auth = NoorAuthService.instance;
    final providers = <String>[
      if (auth.hasGoogleProvider) 'Google',
      if (auth.hasPhoneProvider) bn ? 'মোবাইল' : 'Phone',
    ];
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
                if (user.phoneNumber?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(user.phoneNumber!),
                ],
                const SizedBox(height: 10),
                Text(
                  bn
                      ? 'যুক্ত পদ্ধতি: ' + providers.join(' ও ')
                      : 'Connected: ' + providers.join(' and '),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        _sectionTitle(bn ? 'আরেকটি সাইন-ইন পদ্ধতি যুক্ত করুন' : 'Add another sign-in method'),
        if (!auth.hasGoogleProvider)
          _googleButton(
            label: bn ? 'Google অ্যাকাউন্ট যুক্ত করুন' : 'Connect Google account',
            enabled: canUseAuth,
          ),
        if (!auth.hasPhoneProvider) ...[
          const SizedBox(height: 12),
          _phoneSection(enabled: canUseAuth, isLinking: true),
        ],
        const SizedBox(height: 22),
        OutlinedButton.icon(
          key: const Key('account_sign_out'),
          onPressed: _signOut,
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
        _sectionTitle(bn ? 'অথবা মোবাইল নম্বর দিয়ে' : 'Or use your mobile number'),
        _phoneSection(enabled: enabled, isLinking: false),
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
