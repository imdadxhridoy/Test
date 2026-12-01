import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/ads.dart';
import '../../core/billing.dart';
import '../../core/config.dart';
import '../../core/l10n.dart';
import '../../core/storage.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  void _pickLanguage(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text(ctx.tr('lang_system')),
            trailing: localeNotifier.value == null ? const Icon(Icons.check) : null,
            onTap: () {
              setAppLanguage(null);
              Navigator.pop(ctx);
            },
          ),
          for (final code in supportedLangs)
            ListTile(
              title: Text(langNames[code]!),
              trailing: localeNotifier.value?.languageCode == code ? const Icon(Icons.check) : null,
              onTap: () {
                setAppLanguage(code);
                Navigator.pop(ctx);
              },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adsRemoved = ref.watch(adsRemovedProvider);
    final billing = ref.watch(billingProvider);
    ref.listen(billingProvider.select((s) => s.message), (_, m) {
      if (m != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    });

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings_title'))),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.block),
          title: Text(context.tr(adsRemoved ? 'ads_removed' : 'remove_ads')),
          subtitle: Text(adsRemoved
              ? context.tr('ads_removed_sub')
              : billing.price != null
                  ? context.tr('one_time', {'price': billing.price!})
                  : billing.available
                      ? context.tr('not_available')
                      : context.tr('play_only')),
          enabled: adsRemoved || billing.product != null,
          onTap: adsRemoved ? null : () => ref.read(billingProvider.notifier).buy(),
        ),
        if (!adsRemoved)
          ListTile(
            leading: const Icon(Icons.restore),
            title: Text(context.tr('restore')),
            onTap: () => ref.read(billingProvider.notifier).restore(),
          ),
        ValueListenableBuilder<bool>(
          valueListenable: AdService.instance.privacyOptionsRequired,
          builder: (_, required, __) => required
              ? ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(context.tr('ad_privacy')),
                  onTap: AdService.instance.showPrivacyOptions,
                )
              : const SizedBox.shrink(),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(context.tr('language')),
          subtitle: ValueListenableBuilder<Locale?>(
            valueListenable: localeNotifier,
            builder: (_, l, __) => Text(l == null ? context.tr('lang_system') : langNames[l.languageCode]!),
          ),
          onTap: () => _pickLanguage(context),
        ),
        ListTile(
          leading: const Icon(Icons.star_outline),
          title: Text(context.tr('rate')),
          onTap: () => InAppReview.instance.openStoreListing(),
        ),
        ListTile(
          leading: const Icon(Icons.share_outlined),
          title: Text(context.tr('share_app')),
          onTap: () => Share.share('${context.tr('share_app_text')} ${Config.playStoreUrl}'),
        ),
        ListTile(
          leading: const Icon(Icons.apps),
          title: Text(context.tr('more_apps')),
          onTap: () => _open(Config.developerPageUrl),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.policy_outlined),
          title: Text(context.tr('privacy')),
          onTap: () => _open(Config.privacyPolicyUrl),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(context.tr('about')),
          onTap: () => showAboutDialog(
            context: context,
            applicationName: 'Free Stock Video',
            applicationVersion: '1.0.0',
            applicationLegalese: '© Radon Shadow',
            children: [
              const SizedBox(height: 12),
              Text(context.tr('about_text')),
              TextButton(onPressed: () => _open('https://pixabay.com/service/license-summary/'), child: Text(context.tr('pixabay_license'))),
            ],
          ),
        ),
      ]),
    );
  }
}
