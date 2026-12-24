import 'package:url_launcher/url_launcher.dart';

const webAppUrl = 'https://banca-marketplace.ample.run';

String productLink(String id) => '$webAppUrl/#/product/$id';

/// Opens WhatsApp with the text ready; the person chooses who receives it.
Future<bool> shareOnWhatsApp(String text) => launchUrl(
  // spaces as %20: WhatsApp can show a '+' literally
  Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'),
  mode: LaunchMode.externalApplication,
);

/// The address the app was opened with, read before the router replaces it.
final String startLink = Uri.base.fragment;

/// True until a shared product or shop link has been taken care of.
bool startLinkPending =
    startLink.startsWith('/product/') || startLink.startsWith('/store/');
