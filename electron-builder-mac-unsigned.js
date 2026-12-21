// electron-builder config for building a macOS app WITHOUT an Apple Developer
// certificate (local builds and the fork's GitHub workflow).
//
// - identity '-' : ad-hoc signature (no certificate needed; required for the
//                  app to launch on Apple Silicon)
// - hardenedRuntime false : with ad-hoc signing, the hardened runtime's library
//                  validation would refuse to load the native trackaudio-afv module
// - notarize false : notarization needs an Apple Developer account
//
// macOS blocks the first launch of such an app: System Settings > Privacy &
// Security > "Open Anyway" (or: xattr -cr /Applications/TrackAudio.app).
const base = require('./electron-builder-config.js');

module.exports = {
  ...base,
  mac: {
    ...base.mac,
    identity: '-',
    hardenedRuntime: false,
    notarize: false
  }
};
