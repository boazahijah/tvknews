import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../services/external_link.dart';
import '../theme/app_theme.dart';
import 'official_source_links.dart';
import 'tvk_flag_badge.dart';

/// "செயலி பற்றி" bottom sheet: Tamil disclaimer + how the aggregator works.
class AboutSheet extends StatelessWidget {
  const AboutSheet({super.key, this.linkOpener});

  /// Injectable external-link opener (tests); defaults to `url_launcher`.
  final ExternalLinkOpener? linkOpener;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.accentSoftOf(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const TvkFlagBadge(width: 48, height: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TamilTexts.appName,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        TamilTexts.appTagline,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.mutedOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cachedBackgroundOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.cachedBorderOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_user_outlined, size: 17, color: AppTheme.accentOf(context)),
                      const SizedBox(width: 6),
                      Text(
                        'முக்கியக் குறிப்பு',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.cachedTextOf(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    TamilTexts.disclaimer,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: AppTheme.inkOf(context),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _AboutSection(
              title: 'செய்திகள் எங்கிருந்து வருகின்றன?',
              body:
                  'பல்வேறு ஊடகங்களின் பொதுவான செய்தி ஊட்டங்களிலிருந்து தமிழக வெற்றிக் கழகம் (தவெக) மற்றும் விஜய்யின் அரசியல் தொடர்பான செய்திகள் மட்டும் தானியங்கி முறையில் சேகரிக்கப்படுகின்றன. '
                  'ஒவ்வொரு செய்தியும் அதன் மூல ஊடகத்தின் பெயருடன் செயலிக்குள்ளேயே முழுமையாகப் படிக்கக் கிடைக்கிறது.',
            ),
            const _AboutSection(
              title: 'சுருக்கங்கள் எப்படி உருவாகின்றன?',
              body:
                  'செய்திகளின் தலைப்பும் சுருக்கமும் தமிழில் தானியங்கி முறையில் (AI உதவியுடன்) உருவாக்கப்படுகின்றன. '
                  'தவறுகள் ஏற்படலாம்; முக்கியத் தகவல்களை அசல் செய்தியுடன் ஒப்பிட்டுச் சரிபார்க்கவும்.',
            ),
            const _AboutSection(
              title: 'படங்கள் மற்றும் உரிமை',
              body:
                  'செய்திப் படங்கள் அசல் கட்டுரைப் பக்கத்திலிருந்து மட்டுமே எடுக்கப்படுகின்றன. படம் இல்லாத செய்திகள் படம் இல்லாமல் காட்டப்படும். '
                  'செய்திகளின் உரிமை அந்தந்த ஊடகங்களுக்கே சொந்தம்.',
            ),
            const _AboutSection(
              title: 'அரசு தொடர்பான தகவல்கள் & ஆதாரங்கள்',
              body: TamilTexts.governmentDisclaimer,
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: OfficialSourceLinks(
                onOpen: (source) => openExternalLink(context, source.url, opener: linkOpener),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Column(
                children: [
                  Text(
                    'பதிப்பு ${TamilTexts.appVersion}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.mutedOf(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'தொடர்பு: sisuengine@gmail.com',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.mutedOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkOf(context),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            body,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.6,
              color: AppTheme.bodyOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
