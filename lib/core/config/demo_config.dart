/// Set this to the local API origin for the connected demo; ordinary runs are offline.
const catalogApiBaseUrl = String.fromEnvironment('POPUP_API_BASE_URL');

/// Activate after registering the Android app and supplying its Firebase configuration.
const pushEnabled = bool.fromEnvironment('POPUP_ENABLE_FCM');

const connectedEnabled = bool.fromEnvironment('POPUP_CONNECTED');
