# App Template (Flutter + Clerk + your REST API)

## First run
1. Install Flutter (3.47 or newer).
2. `dart run tool/setup.dart` creates android/ and ios/, adds permissions and app icons.
3. In the Clerk dashboard: enable the **Native API**, turn on first and last name,
   and allow users to delete their accounts.
4. Put your publishable key in `config/dev.json`. Publishable keys only, never secret keys.
5. In one terminal: `dart run tool/mock_server.dart`
6. In another: `flutter run --dart-define-from-file=config/dev.json`

`http://10.0.2.2:8080` works on the Android emulator. On the iOS simulator use
`http://localhost:8080`. On a USB-connected Android phone, run
`adb reverse tcp:8080 tcp:8080` and use `http://localhost:8080`.

## Start a new app
1. Copy this folder and run setup.
2. `dart run tool/rename.dart "My App" com.mycompany.myapp`
3. Change colors and font in `lib/config/app_style.dart`.
4. Replace `assets/logo.png` (1024x1024), then `dart run flutter_launcher_icons`.
5. Write your screens.

## Where things are
    lib/config/     app_config.dart (name, keys), app_style.dart (look)
    lib/core/       API client, CRUD, validators, theme, Clerk helper
    lib/widgets/    AsyncList, empty/error/skeleton, toasts, dialogs, animation
    lib/features/   one folder per screen or feature
    tool/           setup, rename, mock server

## Add your own data
Make a model with `fromJson`, then:

    final notes = Crud<Note>(api, '/notes', Note.fromJson);

`AsyncList` shows it with loading, offline, empty and pull-to-refresh states.
`features/items/` is a full example. Add a tab in `features/home/home_shell.dart`.

## What your server must do
    GET    /items        -> [ {id, title} ]
    POST   /items        -> {id, title}
    GET    /items/:id    -> {id, title}
    PATCH  /items/:id    -> {id, title}
    DELETE /items/:id    -> 204
    DELETE /me           -> 204  (delete all this user's data; safe to repeat)
    POST   /generate_script {prompt} -> {scripts: [text, ...]}
    POST   /video {video_id, title, scripts, audio, video} -> 2xx

Every request has `Authorization: Bearer <Clerk session token>`. Your server
**must verify it** with a Clerk backend SDK, take the user ID from the verified
token (`sub`), and only return or change that user's rows. The mock server does
none of this, so never deploy it.

## Notes
- Clerk saves the session on the device, so users stay signed in.
- Sign-in methods (Google, Apple and so on) are chosen in the Clerk dashboard.
  Social login may need extra native or dashboard setup.
- `clerk_flutter` is a beta and pinned in `pubspec.yaml`. Test before upgrading.
- Google Play also asks for a web link where users can request account deletion.
