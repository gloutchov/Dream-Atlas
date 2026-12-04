# Dream Atlas · User manual

## 1. Requirements and installation

Version `0.1.0` requires macOS 14 or later and an Xcode toolchain with Swift 6. Open Terminal in the project folder, run `bash scripts/build-app.sh`, and open `Dream Atlas.app` at the printed path. You can build and open it in one step with `open "$(bash scripts/build-app.sh)"`.

## 2. First launch and preferences

The app opens the journal window. In **Dream Atlas → Settings**, choose a **Language** and **Appearance**. For example, select **English** and **Dark**, then quit and reopen the app. Your choices persist. **System default** follows macOS preferences and uses the English interface when Italian is not the primary language.

## 3. Writing and searching

1. Choose **New Dream** or press `⌘N`. Enter a title, pick a date if it differs from today, and write in the **Story** field.
2. Click **Save** or press `⌘S`. For example, save a dream titled “The City on the Water.” You can save the title and finish the story later.
3. Use **Search Journal** to find it by title, a phrase from the story, or its date. Search ignores case and accents and also accepts dates in `YYYY-MM-DD` format.
4. Select a dream to read or edit it. If you open another dream or start a new one with unsaved edits, the app asks for confirmation. To delete the selected entry, use the trash button and confirm.

## 4. Updating, copies and removal

To try a later build, quit the app, run the script again, and open the new bundle. The journal lives in `~/Library/Application Support/Dream Atlas/`. For a manual backup, quit all instances and copy the entire folder to private storage. Removing the bundle leaves the archive in the user Library. macOS stores app preferences separately.

## 5. Troubleshooting and limits

If `swift` is unavailable or reports an older toolchain, select the correct Xcode installation and check with `swift --version`. Ad hoc signing supports testing on the development Mac. Gatekeeper may restrict a copy transferred to another Mac.

If saving fails, the text stays in the editor. Resolve the error and try again, or copy the text before closing. Save explicitly before quitting the app. Defaults are 160 characters for the title and 256 KiB of UTF-8 for the story. If another instance has the journal open, quit that instance and choose **Try Again**.

Images, hashtags, map, website and AI are in the [roadmap](PLAN.md). See the [security model](SECURITY_MODEL.md) for data handled by this version.
