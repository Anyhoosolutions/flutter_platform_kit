---
created: 2026-12-21T21:29:43.769Z
---

# Use usePathUrlStrategy in the app template

Web apps built from the template use Flutter's default hash URLs, so a deep link such as /invite/<code> is ignored: the router starts at / and the link is lost (found in glimpseandnudge while testing collaboration invites). Call usePathUrlStrategy() from flutter_web_plugins/url_strategy.dart at the start of main() in the template, add flutter_web_plugins (sdk: flutter) to its pubspec, and check hosting rewrites every path to index.html. Also check the router keeps the opening URL through the auth guard: kaisel decodes the browser URL and then the router's own default /home before the guard runs, so the template's AppCodec should keep the first pending URL until the guard has used it (see glimpseandnudge apps/app/lib/app/routing/app_codec.dart). Consider doing both in anyhoo_app_shell.

## Sub-tasks

- [ ] Add usePathUrlStrategy() to the template main and the flutter_web_plugins dependency
- [ ] Keep the first incoming URL in the template AppCodec until the auth guard has used it
- [ ] Check hosting rewrites and document the change from /#/path to /path URLs

## History

- type: created
  date: 2026-12-21T21:29:43.769Z
  column: Backlog
  fromProgress: 0
  toProgress: 0
