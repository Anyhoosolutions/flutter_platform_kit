## 0.0.5

* Add `AnyhooRemoteConfigService.refresh()` (fetch on demand, e.g. when the app resumes). Own implementations of the
  interface must add it.

## 0.0.4

* Activate cached Remote Config immediately and fetch in the background
* Emit a new values instance on each change
* Seed and update `FakeAnyhooRemoteConfigService`
* Cancel the Firebase update subscription on dispose
* Close the cubit without waiting on an in-flight read

## 0.0.3
 
* RemoteConfigCubit

## 0.0.2
 
* Rename to AnyhooRemoteConfig

## 0.0.1

* Remote config
