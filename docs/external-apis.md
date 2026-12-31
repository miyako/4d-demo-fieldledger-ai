# External API Integrations

FieldLedger integrates two free, public, no-key REST APIs via native `4D.HTTPRequest` (`Project/Sources/Classes/FL_ApiService.4dm`), strictly isolated from core domain integrity.

## 1. Open-Meteo Forecast & Elevation API
- **Endpoint:** `https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}&current=temperature_2m,precipitation,weather_code,wind_speed_10m&timezone=auto`
- **Business Value:** Automatically populates ambient temperature, rainfall, wind speed, WMO weather condition label, and DEM elevation on `FieldVisits` and `Sites`.
- **Cache TTL:** 6 hours in `ApiCache` table (`openmeteo:wx:{lat}:{lon}`).

## 2. OpenStreetMap Nominatim Reverse Geocoder
- **Endpoint:** `https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat={lat}&lon={lon}`
- **Usage Compliance:** Sends explicit identifying `User-Agent: FieldLedger-4D-Demo/1.0 (Clearbrook Environmental; educational demo)` via `New object("User-Agent"; ...)` and caches aggressively to respect rate limits.
- **Cache TTL:** 168 hours (7 days) in `ApiCache` table (`nominatim:rev:{lat}:{lon}`).

## Safety & Offline Guarantees
- Uses explicit `dataType: "text"` with guarded `JSON Parse` inside `Try/Catch`.
- Validates HTTP status codes and response schemas cleanly (`parseOpenMeteoWeather`, `parseNominatimPlace` are pure functions covered by automated tests).
- Persists `weatherSource`, `weatherFetchedAt`, `weatherCacheKey`, `elevationSource`, and `lastEnrichedAt` for full provenance.
- Core sampling, custody, laboratory, and reporting workflows **never** depend on network reachability; failures preserve cached/baseline data with explicit error messages.
