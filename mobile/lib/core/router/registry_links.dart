import 'dart:async';

import 'package:app_links/app_links.dart';

const registryLinkHost = String.fromEnvironment('SHARE_LINK_HOST', defaultValue: 'shagun.app');

/// Only accept links that this app is configured to own, and only registry paths.
String? registryCodeFromLink(Uri uri, {String host = registryLinkHost}) {
  if (uri.userInfo.isNotEmpty || uri.hasPort || uri.hasQuery || uri.hasFragment) return null;
  String? code;
  if (uri.scheme == 'shagun' && uri.host == 'r' && uri.pathSegments.length == 1) {
    code = uri.pathSegments.first;
  } else if (uri.scheme == 'https' && uri.host.toLowerCase() == host.toLowerCase() &&
      uri.pathSegments.length == 2 && uri.pathSegments.first == 'r') {
    code = uri.pathSegments.last;
  }
  if (code == null || !RegExp(r'^[a-z0-9-]{4,40}$', caseSensitive: false).hasMatch(code)) return null;
  return code.toLowerCase();
}

class RegistryLinks {
  RegistryLinks(this.openRegistry);
  final void Function(String code) openRegistry;
  StreamSubscription<Uri>? _subscription;

  void start() {
    _subscription = AppLinks().uriLinkStream.listen((uri) {
      final code = registryCodeFromLink(uri);
      if (code != null) openRegistry(code);
    }, onError: (Object _) {});
  }

  void dispose() => _subscription?.cancel();
}
