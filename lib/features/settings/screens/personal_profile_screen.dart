import '../../../core/localization/noori_labels.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/navigation_provider.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/services/prefs.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../home/models/home_city.dart';
import '../../home/models/prayer_location_preferences.dart';
import '../../home/services/prayer_calculator.dart';
import '../../home/widgets/prayer_location_screen.dart';
import '../models/noor_personal_profile.dart';

class PersonalProfileScreen extends ConsumerStatefulWidget {
  const PersonalProfileScreen({super.key});

  @override
  ConsumerState<PersonalProfileScreen> createState() =>
      _PersonalProfileScreenState();
}

class _PersonalProfileScreenState extends ConsumerState<PersonalProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _phone, _email;
  late String _initialCityId;
  HomeCity? _chosenCity;
  NoorMadhhab? _madhhab;
  PrayerCalculation? _method;
  bool _changedMadhhab = false, _changedMethod = false, _saving = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPrefsProvider);
    final profile = NoorPersonalProfile.read(prefs);
    _name = TextEditingController(text: profile.name);
    _phone = TextEditingController(text: profile.phone);
    _email = TextEditingController(text: profile.email);
    _initialCityId = prefs.getString('home_city') ?? 'dhaka';
    _madhhab = savedNoorMadhhab(prefs);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pick(String language, HomeCity city) async {
    final picked = await pickPrayerLocation(
      context,
      language: language,
      selectedCityId: city.id,
    );
    if (!mounted || picked == null || picked.id == city.id) return;
    setState(() {
      _chosenCity = picked;
      if (picked.countryCode != city.countryCode) {
        _changedMethod = false;
        _method = null;
      }
    });
  }

  Future<void> _save(HomeCity city, bool bn) async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final prefs = ref.read(sharedPrefsProvider);
    final revision = ref.read(homeCityRevisionProvider.notifier);
    final language = ref.read(stringsProvider).lang;
    try {
      final ok = await NoorPersonalProfile(
        name: _name.text,
        phone: _phone.text,
        email: _email.text,
      ).save(prefs);
      if (!ok) throw StateError('Profile was not saved');
      if (_changedMadhhab) {
        final selected = _madhhab;
        final asrKey = prayerPreferenceKey('home_hanafi', city.countryCode);
        final success =
            selected == null
                ? await prefs.remove(noorMadhhabPreference)
                : await prefs.setString(noorMadhhabPreference, selected.name);
        if (!success) throw StateError('Madhhab was not saved');
        // The profile selection replaces this location's older Asr override.
        if (!await prefs.remove(asrKey)) {
          throw StateError('Asr preference was not saved');
        }
      }
      if (_changedMethod) {
        final key = prayerPreferenceKey('home_calc_method', city.countryCode);
        final method = _method;
        final success =
            method == null
                ? await prefs.remove(key)
                : await prefs.setInt(key, method.index);
        if (!success) throw StateError('Prayer method was not saved');
      }
      if (city.id != _initialCityId &&
          !await prefs.setString('home_city', city.id)) {
        throw StateError('Location was not saved');
      }
      if (!mounted) return;
      revision.state++;
      Navigator.of(context).pop();
      // A reminder reschedule must not prevent the saved Home preferences
      // from taking effect.
      if (_changedMadhhab || _changedMethod || city.id != _initialCityId) {
        try {
          await NoorNotificationService.instance.syncFromPreferences(prefs);
        } catch (error) {
          debugPrint('Noor prayer reminder sync failed: ${error.runtimeType}');
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NooriText(
            language == 'bn'
                ? 'সেভ করা যায়নি। আবার চেষ্টা করুন।'
                : extraLabel(language, 'Could not save. Please try again.'),
          ),
        ),
      );
    }
  }

  String _calculationName(
    PrayerCalculation method,
    AppStrings strings,
    bool bn,
  ) => switch (method) {
    PrayerCalculation.karachi => strings.t('karachi'),
    PrayerCalculation.muslimWorldLeague => strings.t('mwl'),
    PrayerCalculation.egyptian => strings.t('egypt'),
    PrayerCalculation.dubai => strings.t('dubai'),
    PrayerCalculation.ummAlQura => bn ? 'উম্মুল কুরা' : 'Umm al-Qura',
    PrayerCalculation.northAmerica =>
      bn ? 'উত্তর আমেরিকা (ISNA)' : 'North America (ISNA)',
    PrayerCalculation.singapore => bn ? 'সিঙ্গাপুর' : 'Singapore',
    PrayerCalculation.qatar => bn ? 'কাতার' : 'Qatar',
  };

  Widget _panel(String title, IconData icon, List<Widget> children) =>
      Container(
        decoration: noorPanel(
          radius: 19,
        ).copyWith(border: Border.all(color: const Color(0xFFC5A65D))),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: noorGold),
                const SizedBox(width: 8),
                Expanded(
                  child: UiCaption(
                    title,
                    style: const TextStyle(
                      color: noorGold,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            ...children,
          ],
        ),
      );

  InputDecoration _label(String label) => InputDecoration(
    labelText: extraLabel(Localizations.localeOf(context).languageCode, label),
    labelStyle: const TextStyle(color: noorIvory),
    filled: true,
    fillColor: const Color(0xFF0A3C2F),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0x90C5A65D)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: noorGold, width: 1.5),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _field(
    String id,
    String title,
    TextEditingController controller, {
    TextInputType? type,
    String? Function(String?)? validate,
  }) => TextFormField(
    textDirection: writingDirection(
      Localizations.localeOf(context).languageCode,
    ),
    key: Key('personal_profile_$id'),
    controller: controller,
    enabled: !_saving,
    keyboardType: type,
    maxLength:
        id == 'email'
            ? 120
            : id == 'phone'
            ? 30
            : 70,
    buildCounter:
        (_, {required currentLength, required isFocused, maxLength}) => null,
    style: const TextStyle(color: noorIvory),
    decoration: _label(title),
    validator: validate,
  );

  Future<T?> _pickOption<T>(String title, List<(T, String)> choices) =>
      showDialog<T>(
        context: context,
        builder:
            (context) => SimpleDialog(
              title: UiCaption(title),
              children: [
                for (final (value, label) in choices)
                  SimpleDialogOption(
                    onPressed: () => Navigator.of(context).pop(value),
                    child: UiCaption(label),
                  ),
              ],
            ),
      );

  Widget _setting(
    String id,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) => Material(
    color: const Color(0xFF0A3C2F),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: Color(0x90C5A65D)),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      key: Key('personal_profile_$id'),
      enabled: !_saving,
      leading: Icon(icon, color: noorGold),
      title: UiCaption(
        title,
        style: const TextStyle(color: noorIvory, fontWeight: FontWeight.w700),
      ),
      subtitle: UiCaption(
        subtitle,
        style: const TextStyle(color: Color(0xFFD3EADB)),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: noorGold),
      onTap: onTap,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final bn = strings.lang == 'bn';
    String local(String text) => extraLabel(strings.lang, text);
    final prefs = ref.read(sharedPrefsProvider);
    final location = ref.watch(prayerCountriesProvider);
    final panelTitle = bn ? 'ব্যক্তিগত প্রোফাইল' : local('Personal profile');
    return Scaffold(
      key: const Key('personal_profile_screen'),
      backgroundColor: noorEmerald,
      appBar: noorAppBar(title: panelTitle),
      body: SafeArea(
        top: false,
        child: location.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(prayerCountriesProvider),
                  child: NooriText(
                    bn ? 'লোকেশন আবার লোড করুন' : local('Reload locations'),
                    style: const TextStyle(color: noorGold),
                  ),
                ),
              ),
          data: (countries) {
            final cities = countries.expand((item) => item.cities);
            final city =
                _chosenCity ??
                cities.firstWhere(
                  (item) => item.id == _initialCityId,
                  orElse: () => cities.first,
                );
            final country = countries.firstWhere(
              (item) => item.code == city.countryCode,
            );
            final saved = prayerSettingsFor(prefs, city);
            final choice =
                _changedMethod
                    ? _method ?? suggestedPrayerCalculation(city.countryCode)
                    : saved.method;
            final asrOverride = prefs.getBool(
              prayerPreferenceKey('home_hanafi', city.countryCode),
            );
            final hanafi =
                _changedMadhhab
                    ? _madhhab?.hanafiAsr ?? suggestedHanafi(city.countryCode)
                    : asrOverride ??
                        _madhhab?.hanafiAsr ??
                        suggestedHanafi(city.countryCode);
            return Form(
              key: _form,
              child: ListView(
                key: const Key('personal_profile_scroll'),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 24),
                children: [
                  _panel(bn ? 'আমার তথ্য' : 'My details', Icons.badge_outlined, [
                    _field('name', bn ? 'নাম' : 'Name', _name),
                    const SizedBox(height: 9),
                    _field(
                      'phone',
                      bn
                          ? 'যোগাযোগ নম্বর (ঐচ্ছিক)'
                          : 'Contact number (optional)',
                      _phone,
                      type: TextInputType.phone,
                    ),
                    const SizedBox(height: 9),
                    _field(
                      'email',
                      bn ? 'ইমেইল (ঐচ্ছিক)' : 'Email (optional)',
                      _email,
                      type: TextInputType.emailAddress,
                      validate: (raw) {
                        final text = raw?.trim() ?? '';
                        if (text.isEmpty ||
                            RegExp(
                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                            ).hasMatch(text))
                          return null;
                        return bn
                            ? 'সঠিক ইমেইল ঠিকানা দিন।'
                            : 'Enter a valid email address.';
                      },
                    ),
                    const SizedBox(height: 9),
                    UiCaption(
                      bn
                          ? 'এই তথ্য নূরীর স্থানীয় প্রোফাইলে থাকে; Google অ্যাকাউন্টের নাম বা ইমেইল বদলায় না।'
                          : 'These details stay in your local Noori profile and do not change your Google account.',
                      style: const TextStyle(
                        color: Color(0xFFD3EADB),
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 11),
                  _panel(
                    bn ? 'নামাজ ও লোকেশন' : 'Prayer and location',
                    Icons.mosque_outlined,
                    [
                      _setting(
                        'location',
                        bn ? 'দেশ ও শহর / জেলা' : 'Country and city / district',
                        '${country.name(strings.lang)} · ${city.name(strings.lang)}',
                        Icons.location_on_outlined,
                        () => _pick(strings.lang, city),
                      ),
                      const SizedBox(height: 8),
                      _setting(
                        'madhhab',
                        bn ? 'মাজহাব' : 'Madhhab',
                        '${local(_madhhab?.label(bn) ?? (bn ? 'নির্বাচিত নয়' : 'Not selected'))} · ${bn ? 'আসর' : local('Asr')}: ${hanafi ? (bn ? 'হানাফি' : local('Hanafi')) : (bn ? 'স্ট্যান্ডার্ড' : local('Standard'))}',
                        Icons.account_balance_outlined,
                        () async {
                          final result = await _pickOption<(NoorMadhhab?,)>(
                            bn ? 'মাজহাব বেছে নিন' : 'Choose a madhhab',
                            [
                              (
                                (null,),
                                bn
                                    ? 'নির্বাচিত নয় / স্থানীয় ডিফল্ট'
                                    : 'Not selected / local default',
                              ),
                              for (final item in NoorMadhhab.values)
                                ((item,), item.label(bn)),
                            ],
                          );
                          if (!mounted || result == null) return;
                          setState(() {
                            _madhhab = result.$1;
                            _changedMadhhab = true;
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      _setting(
                        'method',
                        bn
                            ? 'নামাজের সময় গণনার পদ্ধতি'
                            : 'Prayer time calculation',
                        _calculationName(choice, strings, bn),
                        Icons.schedule_rounded,
                        () async {
                          final result =
                              await _pickOption<(PrayerCalculation?,)>(
                                bn
                                    ? 'নামাজের সময়ের পদ্ধতি'
                                    : 'Prayer calculation method',
                                [
                                  (
                                    (null,),
                                    bn
                                        ? 'দেশ অনুযায়ী ডিফল্ট'
                                        : 'Country default',
                                  ),
                                  for (final method in PrayerCalculation.values)
                                    (
                                      (method,),
                                      _calculationName(method, strings, bn),
                                    ),
                                ],
                              );
                          if (!mounted || result == null) return;
                          setState(() {
                            _method = result.$1;
                            _changedMethod = true;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('personal_profile_save'),
                    onPressed: _saving ? null : () => _save(city, bn),
                    style: FilledButton.styleFrom(
                      backgroundColor: noorGold,
                      foregroundColor: noorEmerald,
                      minimumSize: const Size(0, 49),
                    ),
                    icon: const Icon(Icons.check_rounded),
                    label: UiCaption(
                      _saving
                          ? (bn ? 'সেভ হচ্ছে…' : 'Saving…')
                          : (bn ? 'প্রোফাইল সেভ করুন' : 'Save profile'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
