import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/ads.dart';
import '../../core/billing.dart';
import '../../core/config.dart';
import '../../core/storage.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adsRemoved = ref.watch(adsRemovedProvider);
    final billing = ref.watch(billingProvider);
    ref.listen(billingProvider.select((s) => s.message), (_, m) {
      if (m != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.block),
          title: Text(adsRemoved ? 'Ads removed' : 'Remove Ads'),
          subtitle: Text(adsRemoved
              ? 'Thank you for your support! HD downloads are unlocked.'
              : billing.price != null
                  ? 'One-time purchase · ${billing.price}'
                  : billing.available
                      ? 'Not available right now'
                      : 'Available on Google Play builds'),
          enabled: adsRemoved || billing.product != null,
          onTap: adsRemoved ? null : () => ref.read(billingProvider.notifier).buy(),
        ),
        if (!adsRemoved)
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Restore purchase'),
            onTap: () => ref.read(billingProvider.notifier).restore(),
          ),
        ValueListenableBuilder<bool>(
          valueListenable: AdService.instance.privacyOptionsRequired,
          builder: (_, required, __) => required
              ? ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Ad privacy settings'),
                  onTap: AdService.instance.showPrivacyOptions,
                )
              : const SizedBox.shrink(),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.star_outline),
          title: const Text('Rate us'),
          onTap: () => InAppReview.instance.openStoreListing(),
        ),
        ListTile(
          leading: const Icon(Icons.share_outlined),
          title: const Text('Share this app'),
          onTap: () => Share.share('Free HD stock videos for Reels, Shorts and TikTok-style edits: ${Config.playStoreUrl}'),
        ),
        ListTile(
          leading: const Icon(Icons.apps),
          title: const Text('More apps'),
          onTap: () => _open(Config.developerPageUrl),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.policy_outlined),
          title: const Text('Privacy policy'),
          onTap: () => _open(Config.privacyPolicyUrl),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('About & attribution'),
          onTap: () => showAboutDialog(
            context: context,
            applicationName: 'Free Stock Video',
            applicationVersion: '1.0.0',
            applicationLegalese: '© Radon Shadow',
            children: [
              const SizedBox(height: 12),
              const Text('Videos are provided by Pixabay and are royalty-free under the Pixabay Content License. '
                  'Attribution is not required but is appreciated.\n\n'
                  'If a clip shows identifiable people, brands or logos, please check that your use is suitable. '
                  'This app is not affiliated with Pixabay.'),
              TextButton(onPressed: () => _open('https://pixabay.com/service/license-summary/'), child: const Text('Pixabay license')),
            ],
          ),
        ),
      ]),
    );
  }
}
