# DHYAS.Ai Flutter app

## Local backend integration

The app uses Firebase Phone Authentication for sign-in and the local Next.js
backend for customer details, assets, downloads, and the read-only stories feed.
Keep the backend project beside this folder at
`..\nishitbhaifestiviyaapp--main`.

1. Configure the backend's required environment variables (including
   `MONGODB_URI`) in its local, untracked environment file. Do not commit
   credentials.
2. Start the backend from its folder:

   ```powershell
   Set-Location ..\nishitbhaifestiviyaapp--main
   npm run dev
   ```

3. Run this app from the Flutter project folder. The default API address is
   `http://192.168.1.11:3000` for Android (works on both physical devices on
   the same LAN and emulators) and `http://localhost:3000` for iOS Simulator,
   desktop, and web:

   ```powershell
   flutter run
   ```

   If your backend runs on a different LAN IP or an Android emulator loopback
   (`10.0.2.2`), override the address with `--dart-define`:

   ```powershell
   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000
   ```

   The same `API_BASE_URL` build define can be set to the eventual hosted
   HTTPS backend address without changing source code. Android cleartext HTTP
   is enabled only for debug builds.

Firebase must be configured for this app and have Phone Authentication enabled.
Guest mode remains available without loading customer-specific endpoints.
All phone-number login attempts use Firebase Phone Authentication; no fixed OTP
or test-phone bypass is included in the app.

The backend's story POST and DELETE routes currently have no authorization and
mutate a shared feed. The customer app only reads stories; do not expose those
mutation routes to customers without adding an authenticated admin policy.
The customer and asset APIs also do not validate Firebase identity server-side;
client-side OTP gating alone does not protect customer data. Add backend token
verification and ownership checks before exposing these APIs outside local
development.
