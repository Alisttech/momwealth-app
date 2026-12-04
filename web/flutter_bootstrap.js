{{flutter_js}}
{{flutter_build_config}}

// Start the app. No Flutter service worker: sw.js (registered in index.html) keeps the app installable
// without caching old versions.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
  },
});
