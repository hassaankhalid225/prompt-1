import 'dart:js_interop';

import 'package:web/web.dart';

final JSFunction _ask = ((
  BeforeUnloadEvent event,
) => event.preventDefault()).toJS;

/// While on, closing the tab brings up the browser's own "Leave site?".
void warnBeforeLeaving({required bool on}) => on
    ? window.addEventListener('beforeunload', _ask)
    : window.removeEventListener('beforeunload', _ask);
