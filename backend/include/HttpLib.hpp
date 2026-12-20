#pragma once
// Wrapper around cpp-httplib. On macOS, httplib is built with
// CPPHTTPLIB_USE_CERTS_FROM_MACOSX_KEYCHAIN, which pulls in CoreFoundation and
// Security. Those headers (via MacTypes.h) define `nil` as a macro, which breaks
// msgpack's `msgpack::type::nil` used by afv-native. Remove the macro after the
// Apple headers are in; nothing in this project relies on it.
#include <httplib.h>

#if defined(__APPLE__) && defined(nil)
#undef nil
#endif
