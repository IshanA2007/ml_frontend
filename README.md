# ml_frontend

This is the mobile client for a grid question scoring project I worked on with ML@UVA and the UVA Math Team. It is a Flutter app that lets a user photograph a worksheet or grid, sends the image to the backend for scanning, and shows the result. It pairs with the Flask API in [ml_backend](https://github.com/IshanA2007/ml_backend).

## What it does

- Captures a photo of a grid or worksheet, or picks one from the gallery
- Sends the image to the backend and displays the scanned result
- Lets the user set and save the backend URL, so the app can point at a local server or a deployed one
- Keeps answer keys and settings on the device

## How it is organized

The code sits under `lib/`, split by responsibility:

- `screens/` holds the home, scan, settings, and answer-keys screens
- `services/` holds `ApiService` (talks to the backend, checks its health, uploads images) and `StorageService` (local persistence)
- `models/` holds the data models
- `theme/` holds the app styling

The backend address is not hardcoded. It is entered in Settings and stored with `shared_preferences`, so nothing about your server is baked into the app.

## Running it locally

1. Install Flutter.
2. Run `flutter pub get`.
3. Start a copy of [ml_backend](https://github.com/IshanA2007/ml_backend).
4. Run the app with `flutter run`, open Settings, and point it at your backend URL.
