# SupplyChain-Plus Deployment Notes

## Current Deliverables

- Android release APK:
  `mobile_app/build/app/outputs/flutter-apk/app-release.apk`
- LAN APK:
  `mobile_app/build/app/outputs/flutter-apk/supplysync-lan.apk`
- Public tunnel APK:
  `mobile_app/build/app/outputs/flutter-apk/supplysync-public-tunnel.apk`
- Backend build:
  `backend/dist`
- Render blueprint:
  `render.yaml`

## Important Constraint

The mobile app now uses a backend API for:

- login
- registration
- inventory updates
- inventory item creation
- order creation
- order status updates
- checkout approval
- partner onboarding
- partner messaging
- simulated cashout
- staff activity and report exports

For BlueStacks or any other Android installation to work properly, the backend must be reachable from the app.

## Current Default API Base URL

The app currently defaults to:

`http://10.0.2.2:4000/api/v1`

This works for the Android emulator on the same development machine, but it is not a general BlueStacks deployment URL.

## For Real Presentation Deployment

Use one of these approaches:

1. Host the backend online and rebuild the APK with:

`flutter build apk --release --dart-define API_BASE_URL=https://your-backend-domain/api/v1`

2. Run the backend on your laptop and rebuild the APK with your laptop's LAN IP:

`flutter build apk --release --dart-define API_BASE_URL=http://YOUR-LAPTOP-IP:4000/api/v1`

Example:

`flutter build apk --release --dart-define API_BASE_URL=http://192.168.1.20:4000/api/v1`

3. Deploy the backend to Render and rebuild the APK with the Render URL:

`flutter build apk --release --dart-define API_BASE_URL=https://YOUR-RENDER-SERVICE.onrender.com/api/v1`

## Backend Startup

From `backend/`:

1. Install dependencies:

`npm install`

2. Build:

`npm run build`

3. Start:

`npm start`

## Persistent Online Deployment With Render

This repository now includes `render.yaml` for a persistent backend deployment.

Requirements:

- a GitHub repository containing this project
- a Render account

Steps:

1. Push this project to GitHub.
2. In Render, create a new Blueprint or Web Service from the repo.
3. Render will detect `render.yaml`.
4. Set these secret environment variables in Render:

- `JWT_ACCESS_SECRET`
- `JWT_REFRESH_SECRET`

5. Deploy the service.
6. After Render gives you a URL such as:

`https://supplysync-scm-backend.onrender.com`

rebuild the app:

`flutter build apk --release --dart-define API_BASE_URL=https://supplysync-scm-backend.onrender.com/api/v1`

7. Install the rebuilt APK into BlueStacks.

## Required Environment Variables

At minimum set:

- `JWT_ACCESS_SECRET`
- `JWT_REFRESH_SECRET`
- `JWT_ACCESS_TTL`
- `JWT_REFRESH_TTL`

Optional:

- `PORT`
- `API_PREFIX`

## BlueStacks Installation

1. Open BlueStacks.
2. Drag and drop `app-release.apk` into BlueStacks, or use its APK install option.
3. Launch `SupplyChain-Plus`.

## Recommendation For School Demo

The safest path is:

1. Start the backend on your laptop.
2. Rebuild the APK with your laptop IP as `API_BASE_URL`.
3. Install that APK into BlueStacks.
4. Test login and one inventory/order flow before presentation.

## Simulated Payment Coverage

Cashout remains simulation-only. The app now supports demo payout flows for:

- M-Pesa Paybill
- M-Pesa Till Number
- KCB Bank
- Equity Bank
- Family Bank

No real mobile money or bank integration is executed.

## Quick Tunnel Note

The Cloudflare quick tunnel approach is temporary.

- the URL can change between runs
- the URL only works while the tunnel process is alive
- this is acceptable for a short demo, but not for a permanent deployment

## Current Working LAN URL

Your laptop backend is currently reachable at:

`http://10.150.191.66:4000`
