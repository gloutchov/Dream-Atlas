# Dream Atlas · User manual

## 1. Requirements and installation

The `0.0.0` baseline requires macOS 14 or later and an Xcode toolchain with Swift 6. Open Terminal in the project folder, run `bash scripts/build-app.sh`, and open `Dream Atlas.app` at the printed path. You can build and open it in one step with `open "$(bash scripts/build-app.sh)"`.

## 2. First launch and preferences

The app opens the journal window. In **Dream Atlas → Settings**, choose a **Language** and **Appearance**. For example, select **English** and **Dark**, then quit and reopen the app. Your choices persist. **System default** follows macOS preferences and uses the English interface when Italian is not the primary language.

## 3. Updating and removal

To try a later build, quit the app, run the script again, and open the new bundle. To remove a test build, move its `Dream Atlas.app` to the Trash. macOS manages user preferences for the `it.glaucosilvestri.dreamatlas` identifier.

## 4. Troubleshooting and limits

If `swift` is unavailable or reports an older toolchain, select the correct Xcode installation and check with `swift --version`. Ad hoc signing supports testing on the development Mac. Gatekeeper may restrict a copy transferred to another Mac.

See [PLAN.md](PLAN.md) for the editor, dream database, map, website, and AI features. The data handled by this version is listed in [SECURITY_MODEL.md](SECURITY_MODEL.md).
