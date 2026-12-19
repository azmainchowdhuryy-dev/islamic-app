import 'package:material_ui/material_ui.dart';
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
  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final ok = await NooriBackupService.instance.save(widget.prefs);
      if (mounted)
        message(
          ok
              ? (widget.bengali ? 'ব্যাকআপ সংরক্ষিত হয়েছে' : 'Backup saved')
              : (widget.bengali ? 'সংরক্ষণ বাতিল করা হয়েছে' : 'Save cancelled'),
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
      final data = await NooriBackupService.instance.restore(widget.prefs);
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
    } catch (_) {
      if (mounted)
        message(
          b
              ? 'এই Noori ব্যাকআপটি পড়া যায়নি'
              : 'Could not read this Noori backup',
        );
    }
    if (mounted) setState(() => busy = false);
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: NooriText(text)));
  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: const Icon(Icons.cloud_outlined),
    title: NooriText(widget.bengali ? 'ব্যাকআপ ও রিস্টোর' : 'Backup and restore'),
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
              ? 'ব্যক্তিগত তথ্য নিজের নির্বাচিত ফাইলে থাকবে'
              : 'Personal data is written to the file location you select',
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
