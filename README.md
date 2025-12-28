# Industrial Eye 🏭

A Flutter-based industrial monitoring application that uses machine learning to detect anomalies in real-time sensor data from Arduino devices.

## Features

- **Real-time Monitoring** - Live tracking of temperature, sound, and vibration sensors
- **ML Anomaly Detection** - Autoencoder models detect unusual patterns in sensor data
- **Push Notifications** - Instant alerts when anomalies are detected
- **Historical Data** - View and analyze past sensor readings
- **Learning Mode** - Train custom ML models on your specific equipment
- **Dark/Light Theme** - Supports both themes

## Tech Stack

| Technology | Purpose |
|------------|---------|
| Flutter | Cross-platform mobile framework |
| Firebase Realtime Database | Real-time sensor data streaming |
| Firebase Auth | User authentication |
| Supabase Storage | ML model storage and retrieval |
| TFLite | On-device machine learning inference |
| Cloud Firestore | Configuration and learning data |

## Sensors Monitored

| Sensor | Features Analyzed |
|--------|-------------------|
| **Sound** | MFCC, RMS, Peak, Spectral Centroid, ZCR |
| **Temperature** | Current, Derivative, Moving Average, StdDev |
| **Vibration** | Magnitude, RMS (X/Y/Z), StdDev |

## Project Structure

| Folder | Description |
|--------|-------------|
| `lib/core/helpers/` | Routes and utilities |
| `lib/core/services/` | Shared services (notifications, Arduino monitor, Supabase) |
| `lib/features/auth/` | Authentication (login, auth service) |
| `lib/features/home/realtime/` | Live sensor monitoring dashboard |
| `lib/features/home/history/` | Historical data view |
| `lib/features/home/detections/` | ML anomaly detection |
| `lib/features/onboarding/` | App introduction screens |
| `lib/features/settings/` | App settings |
| `lib/features/splash/` | Splash screen |


## How It Works

1. **Arduino** collects sensor data and sends it to Firebase Realtime Database
2. **App** fetches real-time data and displays it on the dashboard
3. **ML Models** (stored in Supabase) analyze sensor features for anomalies
4. **Notifications** alert users when abnormal patterns are detected
5. **Learning Mode** allows training new models on normal operating conditions

## Getting Started

### Prerequisites

- Flutter SDK (3.0+)
- Android Studio / VS Code
- Firebase project configured
- Supabase project configured

### Installation

1. Clone the repository
2. Install dependencies: `flutter pub get`
3. Add `google-services.json` to `android/app/`
4. Run: `flutter run`

