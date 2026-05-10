# Country Explorer — Flutter Assignment 2

## 1. Student Information

| **Name** | SISAY LEYKUN |
| **Student ID** | ATE/0493/15 |

> ⚠️ **Before submitting:** replace the two placeholder values above with your actual name and student ID.

## 2. Track Chosen
**Track A — Country Explorer App** using the [RestCountries v3.1 API](https://restcountries.com/v3.1)

## 3. App Description
Country Explorer is a Flutter application that lets users browse, search, and explore detailed information about every country in the world. The app fetches live data from the free RestCountries REST API — no API key required.

Key features:
- Scrollable paginated list of all countries (20 per page) with flag, name, region, and capital
- Infinite scroll + "Load more" button pagination
- Full-text search by country name with 400 ms debounce and loading indicator
- Detailed country view: capital, population, area, currencies, languages, timezones, ISO code
- In-memory cache with 5-minute TTL — shows cached data instantly on re-open, refreshes in background
- Visible "Cached" chip badge in the AppBar + cache TTL countdown when serving from cache
- Graceful error handling for offline, timeout, server errors, and malformed JSON
- Retry button on every error state
- Light and dark theme support

## 4. Running Locally

### Prerequisites
- Flutter SDK ≥ 3.0.0
- Dart SDK ≥ 3.0.0
- An internet connection (app calls the live API)

### Steps
```bash
# 1. Clone the repository
git clone https://github.com/<your-username>/flutter-country-explorer.git
cd flutter-country-explorer

# 2. Install dependencies
flutter pub get

# 3. Run on a connected device or emulator
flutter run
```

> **No `.env` file is required** — the RestCountries API is free and needs no API key.

## 5. API Endpoints Used

| Endpoint | Purpose |
|                 |                  |
| `GET /v3.1/all?fields=name,flags,flag,region,subregion,population,cca3,capital` | Fetch all countries for the home list |
| `GET /v3.1/name/{name}` | Search countries by name (search screen) |
| `GET /v3.1/alpha/{code}` | Fetch a single country by ISO alpha-3 code (detail screen) |

Base URL: `https://restcountries.com`

## 6. | Known Limitations & Bugs |
- **Flag images**: A small number of countries return broken PNG flag URLs from the API; the app falls back to the flag emoji in those cases.
- **Area field**: Some territories (e.g. Antarctica) return `null` for area — displayed as `0 km²`.
- **Offline caching**: The cache is in-memory only and does not persist to disk. Closing and reopening the app while offline will show the error state if the cache has not been seeded in the current session.
- **Search 404**: A 404 from the search endpoint means "no match" — treated as an empty result rather than an error.
- **Pagination on search**: Search results are shown in full (no pagination); the total result count for any single country name is small enough that this is not a UX problem.

## 7. Bonus Features Implemented

  Bonus Implementation 
|                |                     |
 -Search debouncing (+5) | `Timer` with 400 ms delay in `SearchScreen`; spinner shown while waiting |
  -Pagination (+5) | 20 countries per page; auto-triggered on scroll (within 200 px of bottom) + "Load more" button |
 -Local caching (+5) | `CountryCache` singleton with 5-minute TTL; cache-hit shows data instantly + background refresh; "Cached" chip badge + TTL countdown shown in AppBar |

## 8. Project Structure
```
lib/
├── main.dart
├── models/
│   └── country.dart
├── services/
│   ├── country_api_service.dart
│   ├── country_cache.dart
│   └── api_exception.dart
└── screens/
    ├── home_screen.dart
    ├── search_screen.dart
    └── detail_screen.dart
```
