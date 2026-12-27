import 'dart:js_interop';

@JS('smartMedFirebase')
external JSObject? get _config;

Map<String, String> webConfig() =>
    (_config?.dartify() as Map?)?.cast<String, String>() ?? {};
