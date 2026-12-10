/// Contracts the app codes against. Swap the mocks for the HTTP client
/// (ASP.NET Core, .NET 8) without touching any screen.
library;

export 'src/address_api.dart';
export 'src/api_exception.dart';
export 'src/auth_api.dart';
export 'src/delivery_api.dart';
export 'src/rider_api.dart';
export 'src/mock/mock_address_api.dart';
export 'src/mock/mock_auth_api.dart';
export 'src/mock/mock_backend.dart';
export 'src/mock/mock_delivery_api.dart';
export 'src/mock/mock_rider_api.dart';
