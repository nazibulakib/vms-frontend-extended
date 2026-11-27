/// Core application constants.
class AppConstants {
  AppConstants._();

  static const String appTitle = 'Vehicle Management System';

  // Responsive Breakpoints for Web
  static const double mobileBreakpoint = 600.0;
  static const double tabletBreakpoint = 1024.0;
  static const double desktopBreakpoint = 1440.0;

  // Pagination defaults
  static const int defaultPageSize = 10;
  static const int defaultPageNumber = 0;

  // Document upload constraints (must match backend configuration)
  static const int maxDocumentSizeBytes = 10 * 1024 * 1024;
  static const List<String> allowedDocumentExtensions = [
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'webp',
  ];
}
