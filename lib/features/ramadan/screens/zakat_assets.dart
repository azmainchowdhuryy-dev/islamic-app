import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/services/companion_schedule.dart';
import '../../../shared/widgets/noor_season_panel.dart';
import '../../../shared/widgets/noori_text.dart';

typedef GoldQuote = ({double perGram, DateTime goldTime, DateTime fxTime});
Future<GoldQuote> loadGold(
  http.Client client,
  String currency,
  DateTime now,
) async {
  Future<Map<String, dynamic>> read(String url) async {
    final r = await client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw const FormatException();
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  // Fixed public endpoints only. No weights, assets or account details leave the phone.
  final data = await Future.wait([
    read('https://api.gold-api.com/price/XAU'),
    read('https://open.er-api.com/v6/latest/USD'),
  ]);
  final gold = data[0], fx = data[1];
  if (gold['symbol'] != 'XAU' ||
      gold['currency'] != 'USD' ||
      fx['base_code'] != 'USD' ||
      fx['result'] != 'success') {
    throw const FormatException();
  }
  final price = (gold['price'] as num).toDouble(),
      rate = (fx['rates'][currency] as num).toDouble();
  final goldTime = DateTime.parse(gold['updatedAt']).toUtc();
  final fxTime = DateTime.fromMillisecondsSinceEpoch(
    (fx['time_last_update_unix'] as int) * 1000,
    isUtc: true,
  );
  for (final stamp in [goldTime, fxTime]) {
    if (now.difference(stamp) > const Duration(hours: 96) ||
        stamp.isAfter(now.add(const Duration(minutes: 5)))) {
      throw const FormatException();
    }
  }
  final value = price * rate / 31.1034768;
  if (price <= 0 || rate <= 0 || !value.isFinite) throw const FormatException();
  return (perGram: value, goldTime: goldTime, fxTime: fxTime);
}

// Cash, deposits, inventory, receivables, silver/other value, gold grams,
// 24K price per gram, deductible liabilities. Empty optional amounts mean zero.
double? zakatNet(List<String> fields, int purity) {
  if (fields.length != 8 || purity < 1 || purity > 24) return null;
  final values = <double>[];
  for (final raw in fields) {
    final s = numericInput(raw.trim());
    if (s.isNotEmpty &&
        !RegExp(r'^([0-9]+(\.[0-9]*)?|\.[0-9]+)$').hasMatch(s)) {
      return null;
    }
    final n = s.isEmpty ? 0.0 : double.tryParse(s);
    if (n == null || !n.isFinite || n < 0 || n >= 1e15) return null;
    values.add(n);
  }
  if (values[5] > 0 && values[6] <= 0) return null;
  if (!values.take(6).any((n) => n > 0)) return null;
  final net =
      values.take(5).fold<double>(0, (s, n) => s + n) +
      values[5] * values[6] * purity / 24 -
      values[7];
  if (!net.isFinite || net >= 1e15) return null;
  return net < 0 ? 0 : net;
}

class AssetBreakdown extends StatefulWidget {
  const AssetBreakdown({super.key, required this.bn, required this.onNet});
  final bool bn;
  final ValueChanged<double?> onNet;
  @override
  State<AssetBreakdown> createState() => _AssetState();
}

class _AssetState extends State<AssetBreakdown> {
  final inputs = List.generate(8, (_) => TextEditingController());
  int purity = 24;
  String currency = 'BDT';
  GoldQuote? quote;
  bool busy = false, failed = false;
  final client = http.Client();
  @override
  void dispose() {
    client.close();
    for (final input in inputs) {
      input.dispose();
    }
    super.dispose();
  }

  double? get net => zakatNet(inputs.map((e) => e.text).toList(), purity);
  void changed() {
    setState(() {});
    widget.onNet(net);
  }

  Future<void> fetch() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final value = await loadGold(client, currency, DateTime.now());
      if (!mounted) return;
      quote = value;
      inputs[6].text = value.perGram.toStringAsFixed(4);
    } catch (_) {
      if (!mounted) return;
      failed = true;
      if (quote != null) {
        quote = null;
        inputs[6].clear();
      }
    } finally {
      if (mounted) {
        busy = false;
        changed();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bn = widget.bn;
    final labels =
        bn
            ? [
              'নগদ',
              'ব্যাংকে জমা',
              'ব্যবসার পণ্য',
              'আদায়যোগ্য পাওনা',
              'রুপা ও অন্যান্য সম্পদের মূল্য',
              'স্বর্ণের ওজন (গ্রাম)',
              '২৪ ক্যারেটের প্রতি গ্রামের দাম',
              'বাদযোগ্য দেনা',
            ]
            : [
              'Cash',
              'Bank deposits',
              'Trade inventory',
              'Collectible receivables',
              'Silver and other assets (value)',
              'Gold weight (g)',
              '24K price per gram',
              'Deductible debts',
            ];
    String stamp(DateTime at) => at.toLocal().toString().substring(0, 16);
    return NoorSeasonPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NooriText(
            bn
                ? 'একই মুদ্রায় লিখুন। ফাঁকা ঘর শূন্য ধরা হবে।'
                : 'Use one currency. Blank optional amounts count as zero.',
          ),
          Wrap(
            spacing: 12,
            children: [
              DropdownButton<String>(
                value: currency,
                items: [
                  for (final c in [
                    'BDT',
                    'USD',
                    'INR',
                    'PKR',
                    'SAR',
                    'AED',
                    'IDR',
                    'MYR',
                    'GBP',
                    'EUR',
                  ])
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged:
                    busy
                        ? null
                        : (v) {
                          if (v == null || v == currency) return;
                          currency = v;
                          inputs[6].clear();
                          quote = null;
                          failed = false;
                          changed();
                        },
              ),
              DropdownButton<int>(
                value: purity,
                items: [
                  for (final k in [24, 22, 21, 20, 18, 14, 10, 9])
                    DropdownMenuItem(value: k, child: Text('${k}K')),
                ],
                onChanged: (k) {
                  purity = k!;
                  changed();
                },
              ),
            ],
          ),
          NooriText(
            bn
                ? 'মুদ্রা বদলালে আগের অঙ্কগুলো স্বয়ংক্রিয়ভাবে রূপান্তর হবে না।'
                : 'Changing currency does not convert the amounts you entered.',
          ),
          for (int i = 0; i < inputs.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextField(
                key: Key('asset_$i'),
                controller: inputs[i],
                enabled: i != 6 || !busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: labels[i],
                  border: const OutlineInputBorder(),
                  suffixText: i == 5 ? 'g' : currency,
                ),
                onChanged: (_) {
                  if (i == 6) {
                    quote = null;
                    failed = false;
                  }
                  changed();
                },
              ),
            ),
            if (i == 6) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                onPressed: busy ? null : fetch,
                label: NooriText(
                  bn ? 'স্বর্ণের বর্তমান দর আনুন' : 'Fetch current gold price',
                ),
              ),
              if (busy) const LinearProgressIndicator(),
              if (failed)
                NooriText(
                  bn
                      ? 'সাম্প্রতিক দর পাওয়া যায়নি। নিজে দর লিখুন।'
                      : 'Recent quote unavailable. Enter a price manually.',
                ),
              if (quote != null)
                NooriText(
                  'Gold-API · ${stamp(quote!.goldTime)}\nFX · ${stamp(quote!.fxTime)}',
                ),
              NooriText(
                bn
                    ? 'আন্তর্জাতিক স্পট দর। স্থানীয় দোকানের দাম আলাদা হতে পারে।'
                    : 'International spot estimate. Local retail prices can differ.',
              ),
              TextButton(
                onPressed:
                    () => launchUrl(Uri.https('www.exchangerate-api.com', '/')),
                child: const Text('Rates by ExchangeRate-API'),
              ),
            ],
          ],
          const SizedBox(height: 12),
          NooriText(
            '${bn ? "নিট সম্পদ" : "Net assets"} · ${net?.toStringAsFixed(2) ?? "—"} $currency',
            style: TextStyle(
              color: seasonInk(context),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
