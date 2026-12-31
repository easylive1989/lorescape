import 'package:context_app/features/narration/domain/models/grounding_info.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Opens the Google Search grounding info as a modal bottom sheet.
///
/// Shows the required "Search Suggestions" rendered content (per
/// Google's grounding usage terms) and any web sources the model
/// cited.
Future<void> showGroundingInfoSheet(
  BuildContext context, {
  required GroundingInfo grounding,
}) => showPanel<void>(
  context: context,
  builder: (_) => GroundingInfoSheet(grounding: grounding),
);

class GroundingInfoSheet extends StatelessWidget {
  final GroundingInfo grounding;

  const GroundingInfoSheet({super.key, required this.grounding});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle('narration.sources_title'.tr(), bottom: 6),
      for (final (index, source) in grounding.sources.indexed)
        LineRow(
          icon: Icons.link,
          title: source.title,
          subtitle: Uri.tryParse(source.uri)?.host,
          hasDivider: index > 0,
          onTap: () => _open(source.uri),
        ),
      if (grounding.renderedContent case final content?) ...[
        const SizedBox(height: 12),
        _SearchEntryPointView(renderedContent: content),
      ],
    ],
  );

  static Future<void> _open(String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _SearchEntryPointView extends StatefulWidget {
  final String renderedContent;

  const _SearchEntryPointView({required this.renderedContent});

  @override
  State<_SearchEntryPointView> createState() => _SearchEntryPointViewState();
}

class _SearchEntryPointViewState extends State<_SearchEntryPointView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null &&
                (uri.scheme == 'http' || uri.scheme == 'https')) {
              launchUrl(uri, mode: LaunchMode.externalApplication);
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadHtmlString(widget.renderedContent);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 96, child: WebViewWidget(controller: _controller));
  }
}
