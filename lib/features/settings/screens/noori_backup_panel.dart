import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/noori_backup_service.dart';

class NooriBackupPanel extends StatefulWidget {
  const NooriBackupPanel({
    super.key,
    required this.prefs,
    required this.bengali,
    required this.onRestored,
  });
  final SharedPreferences prefs;
  final bool bengali;
  final VoidCallback onRestored;
  @override
  State<NooriBackupPanel> createState() => _BackupPanelState();
}

class _BackupPanelState extends State<NooriBackupPanel> {
  bool busy = false;
  Future<String?> _password(bool creating) async {
    if (!mounted) return null;
    final b = widget.bengali;
    var first = '', second = '';
    return showDialog<String>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, refresh) => AlertDialog(
                  title: NooriText(
                    b ? 'ব্যাকআপের পাসওয়ার্ড' : 'Backup password',
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (creating)
                          NooriText(
                            b
                                ? 'অন্তত ১০ অক্ষর দিন। পাসওয়ার্ড হারালে এই ফাইল ফেরানো যাবে না।'
                                : 'Use at least 10 characters. A lost password cannot be recovered.',
                          ),
                        TextField(
                          obscureText: true,
                          enableSuggestions: false,
                          autocorrect: false,
                          maxLength: 256,
                          decoration: InputDecoration(
                            labelText: b ? 'পাসওয়ার্ড' : 'Password',
                          ),
                          onChanged: (v) => refresh(() => first = v),
                        ),
                        if (creating)
                          TextField(
                            obscureText: true,
                            enableSuggestions: false,
                            autocorrect: false,
                            maxLength: 256,
                            decoration: InputDecoration(
                              labelText: b ? 'আবার লিখুন' : 'Confirm password',
                            ),
                            onChanged: (v) => refresh(() => second = v),
                          ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: NooriText(b ? 'বাতিল' : 'Cancel'),
                    ),
                    FilledButton(
                      onPressed:
                          first.length >= 10 &&
                                  first.length <= 256 &&
                                  (!creating || first == second)
                              ? () => Navigator.pop(ctx, first)
                              : null,
                      child: NooriText(b ? 'এগিয়ে যান' : 'Continue'),
                    ),
                  ],
                ),
          ),
    );
  }

  Future<bool> _legacy() async {
    if (!mounted) return false;
    final b = widget.bengali;
    return await showDialog<bool>(
          context: context,
          builder:
              (ctx) => AlertDialog(
                title: NooriText(
                  b ? 'পুরোনো অসুরক্ষিত ব্যাকআপ' : 'Unprotected older backup',
                ),
                content: NooriText(
                  b
                      ? 'নিজের তৈরি ফাইল হলেই ফিরিয়ে আনুন।'
                      : 'Restore only a file that you created and trust.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: NooriText(b ? 'বাতিল' : 'Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: NooriText(b ? 'ফিরিয়ে আনুন' : 'Restore'),
                  ),
                ],
              ),
        ) ??
        false;
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final password = await _password(true);
      if (password == null || !mounted) {
        if (mounted) setState(() => busy = false);
        return;
      }
      final ok = await NooriBackupService.instance.save(
        widget.prefs,
        password: password,
      );
      if (mounted)
        message(
          ok
              ? (widget.bengali ? 'ব্যাকআপ সংরক্ষিত হয়েছে' : 'Backup saved')
              : (widget.bengali ? 'সংরক্ষণ বাতিল করা হয়েছে' : 'Save cancelled'),
        );
    } on PlatformException catch (error) {
      if (mounted)
        message(
          error.code == 'unsupported'
              ? (widget.bengali
                  ? 'এই ফোনে পাসওয়ার্ড সুরক্ষিত ব্যাকআপ সমর্থিত নয়।'
                  : 'This device does not support password-protected backups.')
              : (widget.bengali
                  ? 'পাসওয়ার্ড, ফাইল ও সংরক্ষণের অনুমতি পরীক্ষা করুন।'
                  : 'Check the password, file and storage access.'),
        );
    } catch (_) {
      if (mounted)
        message(
          widget.bengali
              ? 'ব্যাকআপ সংরক্ষণ করা যায়নি'
              : 'Could not save backup',
        );
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> restore() async {
    final b = widget.bengali;
    final approved = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: NooriText(b ? 'ব্যাকআপ ফিরিয়ে আনবেন?' : 'Restore backup?'),
            content: NooriText(
              b
                  ? 'এটি বর্তমান বুকমার্ক, তাসবিহ ও নামাজের হিসাব এবং সংরক্ষিত সেটিংসের জায়গায় ব্যাকআপের তথ্য বসাবে। গুগল লগইন বদলাবে না।'
                  : 'This replaces saved bookmarks, Tasbih, prayer records and settings with the backup. Google sign-in is unchanged.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: NooriText(b ? 'বাতিল' : 'Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: NooriText(b ? 'ফিরিয়ে আনুন' : 'Restore'),
              ),
            ],
          ),
    );
    if (approved != true || busy) return;
    setState(() => busy = true);
    try {
      final data = await NooriBackupService.instance.restore(
        widget.prefs,
        requestPassword: () => _password(false),
        confirmLegacy: _legacy,
      );
      if (!mounted) return;
      if (data == null) {
        message(b ? 'ফিরিয়ে আনা বাতিল হয়েছে' : 'Restore cancelled');
      } else {
        widget.onRestored();
        message(
          b
              ? 'ব্যাকআপ ফিরিয়ে আনা হয়েছে। কুরআনের অডিও আলাদা করে নামাতে হবে।'
              : 'Backup restored. Quran audio must be downloaded again.',
        );
      }
    } on PlatformException catch (error) {
      if (mounted)
        message(
          error.code == 'unsupported'
              ? (widget.bengali
                  ? 'এই ফোনে পাসওয়ার্ড সুরক্ষিত ব্যাকআপ সমর্থিত নয়।'
                  : 'This device does not support password-protected backups.')
              : (widget.bengali
                  ? 'পাসওয়ার্ড, ফাইল ও সংরক্ষণের অনুমতি পরীক্ষা করুন।'
                  : 'Check the password, file and storage access.'),
        );
    } catch (_) {
      if (mounted)
        message(
          b
              ? 'পাসওয়ার্ড বা ফাইল সঠিক নয়। ব্যাকআপ পড়া যায়নি।'
              : 'Check the password and the backup file.',
        );
    }
    if (mounted) setState(() => busy = false);
  }

  void message(String text) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: NooriText(text)));
  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: const Icon(Icons.cloud_outlined),
    title: NooriText(
      widget.bengali ? 'ব্যাকআপ ও রিস্টোর' : 'Backup and restore',
    ),
    subtitle: NooriText(
      widget.bengali
          ? 'ফোনে বা নিজের বেছে নেওয়া ফাইলে'
          : 'On your phone or a file you choose',
    ),
    children: [
      ListTile(
        leading: const Icon(Icons.upload_file),
        title: NooriText(
          widget.bengali ? 'ব্যাকআপ ফাইলে সংরক্ষণ' : 'Save a backup file',
        ),
        subtitle: NooriText(
          widget.bengali
              ? 'পাসওয়ার্ডে সুরক্ষিত ফাইলে প্রোফাইল, আমল, বুকমার্ক ও সেটিংস থাকবে।'
              : 'Protect your profile, activity, bookmarks and settings with a password.',
        ),
        onTap: busy ? null : save,
      ),
      ListTile(
        leading: const Icon(Icons.restore),
        title: NooriText(
          widget.bengali ? 'ব্যাকআপ ফিরিয়ে আনুন' : 'Restore from backup',
        ),
        onTap: busy ? null : restore,
      ),
      if (busy) const LinearProgressIndicator(),
      Padding(
        padding: const EdgeInsets.all(12),
        child: NooriText(
          widget.bengali
              ? 'ব্যাকআপে বুকমার্ক, তাসবিহ, নামাজের হিসাব ও সেটিংস থাকে। লগইন তথ্য, GPS অবস্থান এবং নামানো অডিও এতে থাকে না।'
              : 'Includes bookmarks, Tasbih, prayer logs and preferences. Sign-in credentials, GPS coordinates and downloaded audio are excluded.',
        ),
      ),
    ],
  );
}
