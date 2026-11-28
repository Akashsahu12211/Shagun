# Changes against `shagun (3).zip`

The original Flutter analysis reported three informational diagnostics and exited with code 1. That exit status stopped `scripts/run_all.sh` before its `flutter test` step.

| File | What was wrong | Change | Check fixed |
| --- | --- | --- | --- |
| `mobile/lib/core/config/env.dart` | Dartdoc treated the `<laptop-ip>` placeholder as HTML. | Put the `--dart-define` example in inline code. | `flutter analyze` · `unintended_html_in_doc_comment` |
| `mobile/lib/features/dashboard/dashboard_page.dart` | The empty activity card used a non-constant constructor call even though every argument was constant. | Made the `AppCard` construction constant. | `flutter analyze` · `prefer_const_constructors` |
| `mobile/lib/features/events/create_event_page.dart` | The date-picker callback had an `if` body without braces. | Wrapped the state update in braces. | `flutter analyze` · `curly_braces_in_flow_control_structures` |
| `scripts/run_all.sh` | Flutter 3.50 reports informational deprecations for `package:flutter/material.dart`. The default analyzer exit status skipped `flutter test`, and the runner returned only the API suite's status. | Keep warnings and informational diagnostics visible and allow tests to run when analysis has no errors. Preserve the Flutter phase's failure status when the API suite passes. | Full runner reaches `flutter test` and propagates failures from the Flutter phase. |

The supplied archive already locks the gift row before guest reservations and pledges and uses MySQL's `READ COMMITTED` isolation. The backend and test cases are unchanged in this patch.
