# UniRide alpha source

This is a Flutter starter source bundle for a university bus route and seat reservation app. It uses mock data only: there are no APIs, live tracking, or AI integrations.

## Files

- `lib/screens/login_screen.dart` and `register_screen.dart`: demo authentication screens.
- `lib/screens/home_screen.dart`: choose a pickup stop and university, then browse matching buses.
- `lib/screens/bus_details_screen.dart`: bus schedule, ordered stop list, fare, availability, and reserve action.
- `lib/screens/reservations_screen.dart`: bookings the user made during the current app session.
- `lib/data/mock_bus_data.dart`: sample routes and stops to edit for your university area.

## Run it

Create a new Flutter project, then replace its `lib` folder with the `lib` folder in this bundle. You can also use this bundle's `pubspec.yaml` as the project's pubspec. In the project terminal, run `flutter pub get`, then start the app with `flutter run`.

The demo login accepts any valid-looking email and a password with at least 6 characters. Registration returns to Login. Booking a seat reduces the mock seat count and stores the reservation in memory; it does not contact a transport provider and the sample reservation list resets when the app restarts.
