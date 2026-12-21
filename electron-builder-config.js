module.exports = {
  appId: 'com.vatsim.trackaudio',
  productName: 'TrackAudio',
  directories: {
    buildResources: 'build'
  },
  publish: {
    provider: 'github',
    owner: 'pierr3',
    repo: 'TrackAudio',
    releaseType: 'draft',
    vPrefixedTagName: false
  },
  files: [
    '!**/.vscode/*',
    '!src/*',
    '!electron.vite.config.{js,ts,mjs,cjs}',
    '!{.eslintignore,.eslintrc.cjs,.prettierignore,.prettierrc.yaml,dev-app-update.yml,CHANGELOG.md,README.md}',
    '!{.env,.env.*,.npmrc,pnpm-lock.yaml}',
    '!{.gitignore,.gitmodules,.sentryclirc,MANDATORY_VERSION}',
    '!{tsconfig.json,tsconfig.node.json,tsconfig.web.json}',
    '!backend/*',
    // Never ship build caches, docs, helper scripts or source maps inside app.asar.
    // (.vcpkg-cache alone added ~109 MB to a CI build.)
    '!.vcpkg-cache{,/**}',
    '!docs{,/**}',
    '!scripts{,/**}',
    '!electron-builder-*.js',
    '!out/**/*.map'
  ],
  asarUnpack: ['resources/**', './src/renderer/src/assets/md80_error.mp3'],
  win: {
    executableName: 'trackaudio',
    extraFiles: [
      {
        from: 'backend/build/Release/',
        to: '.',
        filter: ['*.dll']
      },
      {
        from: 'resources/',
        to: 'resources/',
        filter: ['*.wav']
      }
    ]
  },
  nsis: {
    artifactName: '${name}-${version}-${arch}-setup.${ext}',
    shortcutName: '${productName}',
    uninstallDisplayName: '${productName}',
    createDesktopShortcut: 'always',
    include: 'build/installer.nsh'
  },
  mac: {
    // The UI is English-only; drop Chromium's ~110 other locales (~50 MB).
    electronLanguages: ['en'],
    entitlementsInherit: 'build/entitlements.mac.plist',
    notarize: true,
    extraFiles: [
      {
        from: 'resources/',
        to: 'Resources/',
        filter: ['*.wav']
      }
    ]
  },
  dmg: {
    artifactName: '${name}-${version}-${arch}.${ext}'
  },
  linux: {
    target: ['AppImage', 'snap', 'deb', 'rpm'],
    maintainer: 'pierr3',
    category: 'Game',
    extraFiles: [
      {
        from: 'resources/',
        to: 'resources/',
        filter: ['*.wav']
      }
    ]
  },
  appImage: {
    artifactName: '${name}-${version}-${arch}.${ext}'
  },
  npmRebuild: false,
  electronDownload: {
    mirror: 'https://npmmirror.com/mirrors/electron/'
  }
};
