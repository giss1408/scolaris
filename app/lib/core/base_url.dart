/// A build-time server address. The web build is given a path (`/api`): it is resolved against the address the page was served from, so one
/// build works on any host. Phone builds give a full address, which is returned unchanged.
String resolveBase(String configured, {Uri? page}) {
  if (!configured.startsWith('/')) return configured;
  return '${(page ?? Uri.base).origin}${configured.replaceFirst(RegExp(r'/+$'), '')}';
}
