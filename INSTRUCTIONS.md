# Dream Atlas · User manual

## 1. Requirements and installation

Version `0.2.0` requires macOS 14 or later and an Xcode toolchain with Swift 6. Open Terminal in the project folder, run `bash scripts/build-app.sh`, and open `Dream Atlas.app` at the printed path. You can build and open it in one step with `open "$(bash scripts/build-app.sh)"`.

## 2. First launch and preferences

The app opens the journal window. In **Dream Atlas → Settings**, choose a **Language** and **Appearance**. For example, select **English** and **Dark**, then quit and reopen the app. Your choices persist. **System default** follows macOS preferences and uses the English interface when Italian is not the primary language.

## 3. Writing and searching

1. Choose **New Dream** or press `⌘N`. Enter a title, pick a date if it differs from today, and write in the **Story** field.
2. Click **Save** or press `⌘S`. For example, save a dream titled “The City on the Water.” You can save the title and finish the story later.
3. Use **Find text or #tag** to find it by title, a phrase from the story, or its date. Text search ignores case and accents and also accepts dates in `YYYY-MM-DD` format.
4. Select a dream to read or edit it. If you open another dream or start a new one with unsaved edits, the app asks for confirmation. To delete the selected entry, use the trash button and confirm.

## 4. Images and hashtags

- Type `#casa` in the **Story** field to see it appear under **Tags**. Use **Add Tag** to add a tag without changing the story. Use the remove button beside a tag to remove it from the dream. If it appears in the story, the text stays intact and the tag stays hidden until you add it again. Save to keep the changes.
- Enter a single hashtag such as `#casa` in **Find text or #tag** to filter the journal by that exact tag. Tags use up to 48 characters made of Unicode letters, numbers and underscores. `#CASA` and `#casa` are equivalent. `#città` and `#citta` are distinct.
- Use **Add Image** to choose a static JPEG or PNG. The preview appears under **Images**, with an optional **Caption** field. To remove an image, click the trash button beside its caption and confirm. **Save** records images, removals and captions. The app keeps a resized copy in the journal and leaves the original file in place.

## 5. Updating, copies and removal

To try a later build, quit the app, run the script again, and open the new bundle. The journal lives in `~/Library/Application Support/Dream Atlas/`. For a manual backup, quit all instances and copy the entire folder to private storage. Make a copy before upgrading from version `0.1.0`. Version `0.2.0` migrates the database on first launch. To return to `0.1.0`, use the earlier copy. Removing the bundle leaves the archive in the user Library. macOS stores app preferences separately.

## 6. Troubleshooting and limits

If `swift` is unavailable or reports an older toolchain, select the correct Xcode installation and check with `swift --version`. Ad hoc signing supports testing on the development Mac. Gatekeeper may restrict a copy transferred to another Mac.

If saving fails, the text stays in the editor. Resolve the error and try again, or copy the text before closing. Save explicitly before quitting the app. Defaults are 160 characters for the title and 256 KiB of UTF-8 for the story. If another instance has the journal open, quit that instance and choose **Try Again**.

The defaults allow 8 images and 128 manual tag edits per dream. Each input image can have up to 8 MiB and 20 million pixels. The copy in the journal has a maximum edge of 2,048 pixels, and the caption can have up to 300 characters. Developers can adjust these values in `config/app.config.json`.

The map, website and AI are in the [roadmap](PLAN.md). See the [security model](SECURITY_MODEL.md) for data handled by this version.
