## 0.0.1

* First version: `ShareIntentListener`, `sharedContentFrom` / `sharedContentsFrom` / `SharedContentRequest`, and `SharedContentClient` (`save`, `saveAll`) / `SharedSaveResult`, moved from the app copies. A share with several items now saves each text or link item and reports the rest as skipped, where the app copies only handled the first and sent the path of an image as text. The client uses `package:http`, so it also runs on the web instead of answering "device build only".
