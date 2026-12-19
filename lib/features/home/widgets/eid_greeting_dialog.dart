import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

/// A festive Eid greeting shown as a modal preview on the Home screen.
class EidGreetingDialog extends StatelessWidget {
  const EidGreetingDialog({super.key, required this.language});

  final String language;

  @override
  Widget build(BuildContext context) {
    final isBangla = language == 'bn';
    final width = MediaQuery.of(context).size.width;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 390,
          maxHeight: MediaQuery.of(context).size.height * .82,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              Container(
                width: width,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0B443B),
                      Color(0xFF126653),
                      Color(0xFF082F2C),
                    ],
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/images/noor_emerald_mosque.webp',
                          height: 95,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          alignment: Alignment.centerRight,
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(height: 20),
                      NooriText(
                        isBangla ? 'ঈদ মোবারক' : 'EID MUBARAK',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFFFFE7A8),
                          fontSize: isBangla ? 34 : 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: isBangla ? 0 : 2.0,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 74,
                        height: 2,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9C879),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 18),
                      NooriText(
                        isBangla
                            ? 'আল্লাহ আপনার ইবাদত, ত্যাগ ও দোয়া কবুল করুন। আপনার ও আপনার পরিবারের জীবনে বয়ে আনুক শান্তি, আনন্দ ও বরকত।'
                            : 'May Allah accept your prayers, devotion and good deeds. Wishing you and your family peace, happiness and blessings.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFF2F5E9),
                          fontSize: 16,
                          height: 1.7,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      NooriText(
                        isBangla
                            ? 'ঈদের তারিখ স্থানীয় চাঁদ দেখা ও ঘোষণার ওপর নির্ভর করে। অ্যাপের হিসাব স্থানীয় ঘোষণার সঙ্গে মিলিয়ে নিন।'
                            : 'The Eid date depends on local moon sighting and announcements. Confirm the app’s estimate with your local announcement.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFF2F5E9),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1D48F),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 12,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF173D34),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: NooriText(
                            isBangla ? 'ধন্যবাদ' : 'Thank you',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                top: 14,
                left: 18,
                child: Icon(
                  Icons.auto_awesome,
                  color: Color(0xCCFFE7A8),
                  size: 20,
                ),
              ),
              const Positioned(
                top: 34,
                right: 22,
                child: Icon(
                  Icons.star_rounded,
                  color: Color(0xCCFFE7A8),
                  size: 15,
                ),
              ),
              const Positioned(
                top: 112,
                left: 24,
                child: Icon(
                  Icons.star_rounded,
                  color: Color(0xAAFFE7A8),
                  size: 12,
                ),
              ),
              const Positioned(
                top: 180,
                right: 18,
                child: Icon(
                  Icons.auto_awesome,
                  color: Color(0xAAFFE7A8),
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
