import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable.dart';

/// Where the NeuroTrack website lives — the web app plus its privacy policy and
/// account-deletion pages (web/privacy-policy, web/delete-account), published to
/// GitHub Pages by tool/build_github_pages.sh. The phone apps link here; set it
/// for a release with `--dart-define=SITE_URL=https://…/` if the site moves.
const siteUrl = String.fromEnvironment('SITE_URL', defaultValue: 'https://tvesha11.github.io/NeuroTrack/');

/// Pages on the website that the app links to.
abstract final class SiteLinks {
  static Uri get privacyPolicy => _page('privacy-policy/');
  static Uri get deleteAccount => _page('delete-account/');

  /// In the browser the pages sit beside the app, so they resolve against
  /// wherever it is being served from — GitHub Pages, Firebase Hosting or
  /// localhost; the apps use [siteUrl].
  static Uri _page(String path) => (kIsWeb ? Uri.base : Uri.parse(siteUrl)).resolve(path);
}

/// Opens a website page: an in-app browser sheet on phones, a new tab on the web.
Future<void> openSiteLink(BuildContext context, Uri uri) async {
  var opened = false;
  try {
    opened = await launchUrl(uri);
  } catch (_) {
    // Reported below.
  }
  if (!opened && context.mounted) {
    showToast(context, 'Couldn’t open ${uri.host}${uri.path}', icon: CupertinoIcons.exclamationmark_triangle_fill);
  }
}

/// A footnote with a link to a website page in the middle of it:
/// [before], then [link] (underlined, accent), then [after].
class SiteLinkNote extends StatelessWidget {
  const SiteLinkNote({super.key, required this.link, required this.uri, this.before = '', this.after = '', this.style, this.textAlign});

  final String before;
  final String link;
  final String after;
  final Uri uri;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final base = style ?? NTType.footnote.copyWith(color: p.textTertiary);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: before),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Pressable(
              onTap: () => openSiteLink(context, uri),
              semanticLabel: link,
              excludeSemantics: true,
              haptic: false,
              hoverScale: 1,
              focusRadius: 6,
              child: Text(
                link,
                style: base.copyWith(
                  color: p.accent,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: p.accent.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      textAlign: textAlign,
    );
  }
}
