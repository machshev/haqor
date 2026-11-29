import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'boot_failure.dart' show appMessengerKey;
import 'element_hub.dart';
import 'element_link.dart';
import 'element_ref.dart';
import 'tutor/progress_sync.dart' show progressSyncSupported;
import 'tutor/sync_join.dart';

StreamSubscription<Uri>? _linkSub;

/// Follow the links the app is opened with: a shared element's link
/// ([elementLink]) opens that element; a `haqor://join` link offers to join
/// progress sync. Native apps get them from the platform, both the link that
/// started the app and any that arrive while it runs; the web app reads the
/// address it was loaded at.
void listenForLinks() {
  if (kIsWeb) {
    final element = elementFromFragment(Uri.base.fragment);
    if (element != null) unawaited(openElementWhenReady(element));
    return;
  }
  if (_linkSub != null) return;
  try {
    _linkSub = AppLinks().uriLinkStream.listen(
      handleLink,
      onError: (Object error) => debugPrint('link error: $error'),
    );
  } catch (error) {
    // A platform without a link handler: sharing still works one way, and a
    // join link can still be pasted in sync settings.
    debugPrint('links unavailable: $error');
  }
}

/// Act on one link the platform handed the app.
void handleLink(Uri uri) {
  if (uri.scheme == 'haqor' && uri.host == 'join') {
    if (progressSyncSupported) unawaited(offerSyncJoin(uri.toString()));
    return;
  }
  final element = elementFromLink(uri);
  if (element != null) {
    unawaited(openElementWhenReady(element));
  } else if (uri.host == kShareBase.host) {
    // A link to the web app that names nothing this version can open (one
    // made by a newer version, say): the app is open, which is the most it
    // can do.
    appMessengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text('This version of Haqor cannot open that link.'),
      ),
    );
  }
}

/// Open [element] in the reader once there is one: a link can arrive before
/// the reader has been built (the app still installing its data, say), so
/// wait for its [elementHub].
Future<void> openElementWhenReady(ElementRef element) async {
  final hub = elementHub.value;
  if (hub != null) {
    hub.open(element);
    return;
  }
  final ready = Completer<ElementHub>();
  void check() {
    final hub = elementHub.value;
    if (hub != null && !ready.isCompleted) ready.complete(hub);
  }

  elementHub.addListener(check);
  try {
    final hub = await ready.future;
    // Let the reader finish the frame that made it before it is asked to
    // navigate.
    await WidgetsBinding.instance.endOfFrame;
    hub.open(element);
  } finally {
    elementHub.removeListener(check);
  }
}
