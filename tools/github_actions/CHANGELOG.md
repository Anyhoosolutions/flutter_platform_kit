## 1.0.27

- reusable-web-deploy: enable the `dartfunctions` Firebase CLI experiment automatically when a functions codebase is a Dart project (experiments are per-machine, so fresh runners lacked it); new `firebase_experiments` input for others

## 1.0.26

- Add reusable-web-deploy.yml: web build + `firebase deploy` of hosting/functions/firestore/storage for a flavor (per-flavor Firebase project override for staging); manual or `/deploy-web [flavor]` PR comment, never automatic

## 1.0.25

- reusable-android-distribute: fix `npm: command not found` (disk cleanup removed /usr/local/lib/node_modules); add `/deploy-apk [flavor]` PR comment trigger that builds the PR head and comments the version back

## 1.0.24

- Add reusable-android-distribute.yml: build a flavor's APK and upload to Firebase App Distribution (tag or manual)

## 1.0.23

- Add reusable-web-preview.yml: Firebase Hosting preview channel per PR, triggered by a `/preview` comment

## 1.0.22

- Fix Ts generation verification

## 1.0.21

- Fix release info variables

## 1.0.20

- Print permissions

## 1.0.19

- Better printing of input files

## 1.0.18

- Print inputs

## 1.0.17

- Fix: Allow for version override

## 1.0.16

- Allow for version override

## 1.0.15

- Bug fix for debugging SOPS_AGE_KEY

## 1.0.14

- Better headers

## 1.0.13

- Add headers

## 1.0.12 

- Fix for firebase app distribution groups

## 1.0.11

- Add **copy-shared-models-to-docs** action: generates `docs/shared_models.md` from Dart freezed shared models (clean Dart, no freezed boilerplate). Integrated into the upload_docs workflow.

## 1.0.10 

- Fix for setting variable

## 1.0.9

- Listing APK files

## 1.0.8

- Showing APK info

## 1.0.7

- Add SOPS_AGE_KEY as an input

## 1.0.6

- Fix release_info.dart

## 1.0.5

- Skip deploying if label exist

## 1.0.4

- Conditional deployments
- Renaming directory. Breaking change!

## 1.0.3

- Try to fix APK deployment. Try 2

## 1.0.2

- Try to fix APK deployment

## 1.0.1

- More in deploy action.

## 1.0.0

- Initial version.
