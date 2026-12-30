# Dream Atlas · User manual

## 1. Requirements and installation

Version `0.25.1` requires macOS 14 or later. The Apple Silicon packages are available from the [latest GitHub release](https://github.com/gloutchov/Dream-Atlas/releases/latest) for users with repository access. Open the DMG, drag **Dream Atlas** to **Applications**, and eject the disk image. If you use the ZIP, extract it and move **Dream Atlas.app** to **Applications**. To verify the downloads, put both packages and `SHA256SUMS.txt` in the same folder and run `shasum -a 256 -c SHA256SUMS.txt`. The bundle is ad hoc signed without notarization, so macOS can show a Gatekeeper warning.

Building from source requires an Xcode toolchain with Swift 6. In Terminal, open the project folder and run `open "$(bash scripts/build-app.sh)"`.

To test with a separate archive, run `bash scripts/build-app.sh --review` and open **Dream Atlas Review** at the printed path. Create a sample dream with **New Dream** when you first open the review copy.

## 2. First launch and preferences

The logo appears next to the **Dream Atlas** title in the window toolbar. The same artwork, with rounded transparent corners, is the Dream Atlas icon in Finder and the Dock.

The app opens the journal window. In **Dream Atlas → Settings**, choose a **Language** and **Appearance**. For example, select **English** and **Dark**, then quit and reopen the app. Your choices persist. **System default** follows macOS preferences and uses the English interface when Italian is not the primary language.

### Database location and backups

Under **Settings → General → Journal Database**, you can see the path to `journal.store`. **Change Folder…** lets you select a folder on a local disk. On the next launch, the app creates a **Dream Atlas** subfolder, adding a number when needed, and copies the database before using the new location. The original copy stays in place. Changes saved before quitting are included. You can choose **Cancel Change** before restarting.

**Create Backup…** saves a standalone copy of `journal.store` in a dated subfolder at the selected destination. You can leave the app open. The backup includes saved dreams and interpretations, tags, journal images, notes and captions. Wiki files, reference photos, blog history, preferences, credentials and open drafts are outside the database. Keep your backups in a private location.

If the folder change fails, the app opens the current database and shows the pending change. If the configured database on an external disk is unavailable, reconnect the disk and choose **Try Again**.

## 3. Writing and searching

Under **Journal**, choose **Active** or **Archived**. The sidebar counts all entries in the selected view, including while searching.

1. Choose **New Dream** or press `⌘N`. Enter a title, pick a date if it differs from today, and write in the **Story** field.
2. Click **Save** or press `⌘S`. For example, save a dream titled “The City on the Water.” You can save the title and finish the story later.
3. Use **Find text or #tag** to find it by title, a phrase from the story, or its date. Text search ignores case and accents and also accepts dates in `YYYY-MM-DD` format.
4. Select a saved dream to read it and copy its text. Click **Edit**, immediately to the right of **New Dream**. **Save** returns to the reading view. **Cancel Editing** asks for confirmation if there are changes to discard. The app also asks for confirmation if you switch to another dream with an unsaved draft. In the reading view, click **Archive** to move the dream to **Archived**. Find it there using search and click **Restore** to return it to the active list. To delete it permanently, click **Delete Dream** (the trash button) and confirm. This also deletes its linked interpretations, including archived ones.

Archived dreams are excluded from the Journal map and future blog editions, including the **What you missed…** page. Previously exported or published copies retain the original edition’s contents.

## 4. Formatting, links and footnotes

The **Story** area follows the window’s width and height. Footnotes and tags scroll in the pane below. Drag the divider to adjust the space between the panes.

- Use **Bold**, **Italic**, **Underline**, **Superscript** and **Subscript** on a selection. With no selection, the style applies to new typing. Use the point-size menu to change font size. **Alignment** applies to paragraphs and offers left, center, right and justified.
- Click the quote button `"` to toggle paragraph indentation and italics. For dialogue, type `<<` and `>>` to get `«` and `»`. `⌘Z` restores the text as it was before the second keystroke.
- Select the words you want to link, open **Web Link** and enter an `https://` or `http://` address. To remove the link, apply an empty address to the selection. In the reading view, clicking the link opens the browser.
- Move the cursor after the sentence and click **Insert Footnote**. Notes are numbered in reading order. Edit a note with the button beside it. To remove it, select and delete its marker in the story, then save.

## 5. Images and hashtags

- Type `#casa` in the **Story** field to see it appear under **Tags**. Use **Add Tag** to add a tag without changing the story. Use the remove button beside a tag to remove it from the dream. If it appears in the story, the text stays intact and the tag stays hidden until you add it again. Save to keep the changes.
- Enter a single hashtag such as `#casa` in **Find text or #tag** to filter the journal by that exact tag. Tags use up to 48 characters made of Unicode letters, numbers and underscores. `#CASA` and `#casa` are equivalent. `#città` and `#citta` are distinct.
- Put the cursor where the image belongs and use **Image → Insert Image…** to choose a static JPEG or PNG. Under the image’s name, choose **Edit Caption** or **Move to Cursor**.
- Open **Image → image name → Layout**. Choose **Image on the Left** or **Image on the Right** to wrap text beside the photo and resume full width below it. Use **On a Separate Line** for a block layout. To remove it, select the image in the story and press Delete. Click **Save** to keep your changes. Images from earlier versions appear at the end of the story in their original order. The journal stores a resized copy.

### Generating an image in the editor

1. Under **Settings → Remote AI**, select **OpenAI** and save the API key in Keychain. Under **Image Generation**, click **Load image models**, choose an available model, and turn on **Enable OpenAI image generation**. Your choice is saved on the Mac. Image generation has its own opt-in and model and requires **Allow sending data to remote AI**. The app reads the configured key’s catalog on request. Access may depend on project permissions and organization verification. [OpenAI image generation](https://developers.openai.com/api/docs/guides/image-generation) · [API billing](https://help.openai.com/en/articles/9039756-managing-billing-for-chatgpt-and-the-api-platform)
2. Open **Edit** or **New Dream**, place the cursor in the story, and choose **Image → Generate Image…**. The editable prompt starts from the current editor text, including draft changes. **Add Photos…** accepts optional JPEG or PNG references with a **Comment** per photo. The default configuration allows up to four photos totaling 8 MiB after local conversion.
3. Click **Review Request…** to inspect the model, destination, prompt and photos with their comments. **Send to OpenAI** authorizes that single API request, which may incur charges. **Stop** cancels the wait on this Mac. OpenAI may already have received the request. Byte limits and the timeout are configurable in `config/app.config.json`.
4. Review the result, add a **Caption** if you want, and click **Insert into Text**. The image goes into the draft at the cursor. Move it or change its **Layout** from the **Image** menu, then click **Save** in the editor to keep it. If the draft changed during generation, reopen **Generate Image…** from the updated draft. The blog uses the image saved with the story. Before publishing, also review any personal details recognizable in the illustration. The prompt, reference photos and their comments stay out of blog files.

## 6. Correlation map

1. Click **Map** in the toolbar or press `⌘⇧M`. The 3D graph always opens with all active dreams. It includes isolated dreams and shows shared tags as nodes connecting stories.
2. Drag the graph to rotate in two directions. Pinch on the trackpad or use the **Zoom** slider. The rotation buttons also work from the keyboard. **Reset Map** restores the full overview, clears filters and resets the camera.
3. Click a tag node or choose it under **Shared Tags** to narrow the graph to that tag. Use **Find text or #tag** to search by title, text, date or hashtag. You can browse dreams in the list when there is too little space for their labels on the graph.
4. Click a dream node or list entry to focus on its connections. The single-dream view shows up to 24 tags and 60 related dreams at a time. **Open in Journal** opens the centered dream. If a draft has edits, the app asks for confirmation before switching dreams. With keyboard navigation enabled, use `Tab` to move between controls, `Space` to activate them and `Esc` to close.

The graph uses saved tags. After editing a tag, save and reopen the map. You can also open an isolated dream from the graph.

## 7. PDF and printing

Open the saved dream in the reading view and choose **Export or Print**. Use **Export PDF…** to choose where to save the file. **Print…** or `⌘P` opens the macOS print panel. PDF and print share a layout. Each image and caption uses a separate block. Footnotes appear at the bottom of their pages. A long note can continue on later pages. Web links in the PDF remain clickable.

## 8. Static blog

1. Set the **Site title** in **Dream Atlas → Settings → Blog**, or edit it in the **Blog** window. The title is saved on this Mac. Leave the field blank to use **Blog Title**. Enter an HTTPS URL in **Main website URL** to show the house icon on the right of the same header as the logo and title. The header appears on the home page, stories and archive. Leave the address blank to hide the icon. Select stories under **Saved dreams**. The blog uses the latest saved version of each dream.
2. All boxes start unchecked. Use **Select all** to check every story or clear all checkboxes. A dash means some stories are selected. Activating the checkbox in this state selects every story. Each selected story includes all its images and captions. Clearing the story’s checkbox excludes them from the edition. The site preserves story formatting and links to footnotes at the bottom of the story page. On wide screens, text wraps around images according to the saved layout. On narrow screens, images appear on separate lines.
3. Click **Generate preview**. The logo and title sit on the left of the header. On the home page, the newest dream leads with a panoramic feature. **More stories** appear in a responsive grid. The blog draws celestial covers in CSS for stories without a photo. The design follows the browser’s light or dark appearance and motion preference. The total below the list includes the featured story. Open a story from its title or cover to review its text, footnotes, links and captions. Use **All stories** or **Home page** to return to the home page. The browser shows the Dream Atlas icon in tabs for the home page and posts, both in local exports and after publishing. External links, including the house icon, open in the browser from the exported or published site. The preview stays offline. If you change the title, main website URL or selection, generate a fresh preview. If the preview reports a loading error, click **Home page** to reload it. During generation or export, **Stop** cancels the operation and keeps the selection.
4. Click **Export site…**, choose a folder, and confirm with **Export here**. The app creates a new subfolder and adds a suffix if the name is taken. Use **Show in Finder** and open `index.html` in a browser. Keep the site files and folders together. The design follows the system or browser theme and adapts to small screens.

Recognized hashtags appear as words in blog stories and excerpts. For example, `#sea` appears as `sea`. The journal text keeps the `#`. To update an existing edition, generate a fresh preview and export or publish it again.

When you click **Generate preview**, the app prepares images from all selected stories, including older ones. The copies have a maximum edge of 1,600 pixels for desktop and 720 pixels for narrow screens by default. Both values are configurable. The blog uses WebP when it produces a smaller file and otherwise uses JPEG or PNG. It preserves aspect ratio, transparency, orientation and captions. The journal keeps the attachments used by the editor and PDFs. To update the images on an already published site, generate and publish a fresh edition.

Preview and export depend on available disk space. If space runs out, free up space or reduce the selection and try again. If the edition exceeds GitHub Pages limits, you can still use **Export site…**. Anyone with a copy of the exported folder can read the selected content, including text, URLs and image pixels.

#### Reusing reference photos

Under **Settings → Reference Photos**, click **Add Photo…**, choose a JPEG or PNG, enter a **Name** and optional **Comment**, then click **Save**. Use **Edit Photo…** to update the name and comment or click **Replace Photo…**. The trash button asks for confirmation before removing the copy from the library. Illustrations already saved to stories stay in the journal. The default library limit is 24 photos and 48 MiB in total, including library data.

From **Generate Image…**, open **Choose from Library** and click **Attach** on the photos you want. The selection starts empty. Use **Add Photos…** to add files from your Mac for the current request. Both sources share the request limit. When you edit a comment in the editor, the change applies to the current request. The library name helps you recognize the photo on your Mac. If an attached library photo changes or is removed, the app drops it from the selection and asks you to review the request again.

### Selecting by dream year

The **Saved dreams** list groups stories by the year of the date set in the editor. Use the checkbox beside a year to select its group and the individual story checkboxes to refine the selection. This also applies to existing and unpublished dreams.

To add **What you missed…**, enable the checkbox and generate the preview. The page lists titles of active dreams omitted from the edition that Dream Atlas recorded after a confirmed publication to the same GitHub Pages site, including publications from the current year. Titles are grouped by their first recorded publication year. If you close the sheet while Pages is building, return to Blog and click **Check pending publications**. Review the archive in the preview before publishing. The history starts with publications recorded by Dream Atlas 0.15.0.

### Publishing to GitHub Pages

1. Prepare a public repository dedicated to the blog, with `main` as its default branch and an empty `/docs/.nojekyll` file. In GitHub Pages, choose **Deploy from a branch**, then **main** and **/docs**. Use the default address or an HTTPS domain configured in **Settings → Pages → Custom domain**. GitHub adds `/docs/CNAME` for the custom domain. Dream Atlas checks its contents and keeps it in new editions. Keep other manually maintained files outside `/docs`.
2. Open **Dream Atlas → Settings → GitHub**. **Publish on GitHub…** opens the same setup on your first attempt after generating a preview. Enter the GitHub owner, repository name and numeric ID. **Find the repository ID on GitHub** opens the repository’s public metadata in the browser. Copy the value of the `id` field.
3. If you already have a clone of the blog, choose **Import from a Git clone…** and select its folder. The app suggests the owner and name from `origin` for GitHub HTTPS and SSH URLs. Review the values, fill in the ID and save. You can always enter the details manually, including on a Mac without Git.
4. Use **Create a token on GitHub** to create a fine-grained token restricted to your blog repository. Set **Contents** to **Read and write** and **Pages** to **Read-only**. Paste the token and click **Save GitHub settings**. Local preferences hold the destination, and Keychain holds the token. To replace it, paste the new token and save. Use **Remove token** to remove it from this Mac. You can revoke it on GitHub.
5. Generate the preview and review every selected story. Click **Publish on GitHub…**, check the destination, contents and total size in MB, then click **Publish**. During and after the upload, the sheet shows the MB of file content sent in that attempt. Reused files already on GitHub do not increase the counter. Each edition replaces the site content. Previous editions may remain in the public repository’s history. The journal, drafts and deselected stories with their images stay on the Mac.
6. If GitHub is still building the site, click **Refresh status**. When the build finishes, **Open blog** loads the home page with the published edition identifier. If the repository changed during publishing, check the deployed content and generate a fresh preview before retrying.

[GitHub Pages setup](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site) · [GitHub tokens](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens)

## 9. Local AI

AI is optional and starts disabled. Run the provider’s server on the same Mac at `127.0.0.1` and prepare a text generation model.

| Provider | Default port | Setup |
| --- | --- | --- |
| Ollama | `11434` | Install a local model and disable cloud features. Add `"disable_ollama_cloud": true` to `~/.ollama/server.json` and restart Ollama, or run `OLLAMA_NO_CLOUD=1 ollama serve` when the port is free. [Local-only mode](https://docs.ollama.com/faq#how-do-i-disable-ollama-cloud-features) |
| LM Studio | `1234` | Start the server from the **Developer** tab and load a local GGUF or MLX chat model. If authentication is enabled, use the server’s key. [LM Studio server](https://lmstudio.ai/docs/cli/serve/server-start) |
| Unsloth Studio | `8888` | Start the local API and load a GGUF chat model. Create an inference-only key in **Settings → API**. If you start Studio from the command line, use `--disable-tools`. [Unsloth local API](https://unsloth.ai/docs/basics/api) |
| Colibrì | `8000` | Start `coli serve` on `127.0.0.1` with a local chat model loaded. If you set an API key, enter it in the app. [Colibrì API](https://github.com/JustVugg/colibri/blob/main/docs/api.md) |
| Strata Desktop | `8791` | Install Strata Desktop on an Apple Silicon Mac with macOS 15 or later and load a native chat model. In **Serving**, copy the port of the address on this Mac. If you set an API key for that endpoint, enter it in Dream Atlas. Verified with Strata Desktop 0.2.29. [Strata for Mac](https://github.com/Niko1221/Strata/blob/main/docs/MAC.md) |

1. Open **Dream Atlas → Settings → Local AI** and choose a **Provider** and **Local port**. If required, enter the **Local API key** and click **Save key**. Keychain stores keys by provider and port. **Remove key** removes the key for the displayed port.
2. Click **Check and load models** to refresh the list, choose a **Local model** and switch on **Enable local AI**. Dream Atlas uses models already available on the server. It remembers the port and model for each provider and keeps existing Ollama preferences.
3. Open a saved story in the reading view. In the menu named after the provider, choose **Check spelling and grammar…** or **Ask for reflection prompts…**. Click **Run locally** to send the text to the service on this Mac. **Stop** cancels the operation in the app.
4. To proofread, compare **Original** and **Suggestion**. **Open suggestion in editor** creates a draft with the proposed correction. Read it before saving. Reflection prompts appear in a separate panel and are discarded when it closes.

To proofread a sentence in the editor, select it and click **Proofread selection…**. Select text only, leaving out images and footnote markers. Click **Run locally**, compare versions and choose **Apply to selection**. Use `⌘Z` to undo the replacement. Click **Save** to keep it in the journal.

In **Settings → Local AI**, change **AI text limit (UTF-8 bytes)** and click **Save**. The initial value is 6,000 and the allowed range is 128 to 24,000 bytes. For example, a story of 8,420 bytes can be processed with a 12,000-byte limit if it fits the model’s context window. The review dialog shows the size of the text when it exceeds the limit. Proofreading also has a default limit of 60 formatted fragments.

Use **Advanced** to set temperature (0–1), maximum response tokens (64–8,192), and timeout (10–300 seconds) for the selected local provider. For Ollama you can also set the context window (512–131,072 tokens) or leave the field blank to use the server configuration. For other local providers, use the model options on the server. A larger window can require more memory. **Restore Defaults** resets the section in which you click it.

If verification fails, check the service, port, key, model and local-only setup. If the model cannot fit in memory, choose a smaller one. Use trusted local servers.

### Saved interpretations

Open a saved dream and choose **Generate Interpretation…** from the local provider menu. Click **Run locally**, review the text and suggested tags, then click **Save Interpretation**. Each save adds an entry to the history. Closing the preview discards the suggestion. To generate another interpretation, return to the dream and repeat the request.

Open the **Interpretations** tab beside **Journal**. You can browse, search and open saved results with AI turned off. In the journal, use **Interpretations (N)** to see the readings linked to a dream. In a reading, **Open Dream** returns to the original story. The **Interpretation Map** toolbar button opens the 3D graph of model-suggested tags. Its dream-title nodes open interpretations in the archive.

The **Interpretations** sidebar shows the total number of interpretations in **Active** or **Archived**. Search filters the list while keeping the view total visible. Select an entry and click **Archive**. Find it under **Archived** and click **Restore** to return it to the active list. The map shows active interpretations. Click **Delete Interpretation** (the trash button) and confirm to remove that individual reading.

Dreams and interpretations have independent archive states. **Open Dream** opens the linked story even when it is archived. Interpretation text and tags stay in the local archive and are excluded from the blog.

### Remote AI

In **Settings → Remote AI**, **AI text limit (UTF-8 bytes)** has the same allowed range as the local tab and is saved independently. If the model reports insufficient context, choose a model with a larger context window or a shorter text.

1. Open **Dream Atlas → Settings → Remote AI**. Choose OpenAI, Grok, Gemini or Claude. Enter that provider’s API key and click **Save key**. Each key is stored separately in Keychain on this Mac. **Remove key** deletes it from this Mac after confirmation.
2. For Claude, enter the **workspace ID** if your key requires one. Click **Check access and load models**. If you have just pasted the key, **Save key and load models** does both. The check uses your key to read the provider’s catalog. Select an entry under **Remote model**. The choice is saved immediately and the list reflects the access granted by your key. For text features, turn on **Enable remote AI**. Turn on **Allow sending data to remote AI** to authorize the selected provider to receive the data needed by the features you use, including automatic tags if you select a remote model. The same permission applies to OpenAI illustrations. You can revoke it at any time in the same tab.
3. Open a saved dream and use **AI assistance** for proofreading, reflections or interpretations. To proofread only part of a draft, select it and use **Proofread selection…**. If both modes are configured, select **Remote AI** in the processing window. Review the provider, address, model and **Text to send**, then click **Send to provider**. This button starts the task after you review the text. The request may incur charges on your account.

The outgoing text is subject to the selected provider’s policies. The app excludes images, footnotes and journal metadata. Accepted interpretations are saved in the local journal as usual. **Stop** cancels the wait on this Mac. The provider may already have received the text. Turn off **Enable remote AI** to remove the option from the assistance workflows.

For OpenAI, use a [platform API key](https://developers.openai.com/api/docs/guides/api-keys). [API billing](https://help.openai.com/en/articles/9039756-managing-billing-for-chatgpt-and-the-api-platform) is separate from the ChatGPT subscription. Each other provider uses its own API key.

### Automatic tags

Under **Settings → General → Automatic Tags**, turn on **Add tags to untagged stories**. **AI for tags** defaults to **Local AI**. You can select **Remote AI** if you have configured a remote model and allowed sending data in **Settings → Remote AI**. If the selected model is unavailable, the stories remain unprocessed.

At startup the app asks whether to add tags to existing active stories that have text and no tags, including stories in a restored journal. When you click **Save** on an active untagged story, the save finishes immediately and AI generates and applies the tags in the background. Hashtags in the story and tags you added manually count as existing tags. If you reopen and edit the story before the response, the app discards the earlier suggestion. You can stop processing from the status bar. New tags appear in the journal and map like manually added tags.

### Journal chat and wiki

1. Click **Chat and Wiki**, beside the left sidebar toggle, to show or hide the right panel. The two panels have independent controls. In a compact toolbar, both controls appear in the `»` menu. You can also press `⌥⌘S` to show or hide the left sidebar. Use **Model** to choose the local or remote model configured in Settings.
2. Select a dream to discuss its saved story and linked interpretations. Selecting an interpretation switches the scope to its source dream. Use **Show the entire journal chat** to clear the selection. In **Entire Journal**, the app searches the Mac for relevant excerpts from saved dreams and interpretations, including archived entries. Use **Journal Sources** to reopen a referenced entry.
3. With a remote model and cloud permission enabled, click **Send** in a single-dream chat. For the entire journal, **Review and Send…** shows the provider address, model, instructions, selected conversation history, and excerpts. A review also opens before remote wiki analysis. Turn on **Include Wiki Excerpts** to prepare them, then separately confirm sending the excerpts or any conversation history derived from them.
4. Conversations are separate for each dream and the entire journal. They stay in memory while the app runs and are cleared when the archive changes. **New Chat** resets the current conversation after confirmation. The context window and configurable AI text limit determine how much text fits into each request.

In the **Wiki** tab, click **Analyze Dream** for the selected dream or **Analyze Next Dream** to process an entry that still lacks a wiki page. An analysis can propose tags even for an untagged dream, suggest synonyms and explain relationships between sources. Pages stay in the local wiki after the app closes. Click **Review Tags…**, choose the tags you want to add, and click **Save Selected Tags**.

The app updates the index, topic pages and log when an analysis completes. If a source is deleted or its text, title or date changes, the app removes wiki pages that reference it. You can then analyze the dream again. Markdown pages live in the archive’s private `wiki/` folder. The `current` file identifies the edition containing `index.md` and `log.md`.

## 10. Updating, copies and removal

To update Dream Atlas, quit the app and replace the bundle in **Applications** with the new release. If you build from source, run the script again and open the new bundle. The default database location is `~/Library/Application Support/Dream Atlas/`. Before upgrading, save a database backup. To back up all local files, quit all instances and copy the Application Support folder and any external database folder to private storage. The journal uses SwiftData schema V5, introduced in version `0.19.0`. Archives using schemas V1–V4 are migrated automatically to V5 on first launch; dreams and interpretations existing before migration to V5 remain active. To return to the previous version, do not reopen the migrated archive with it: with the app closed, restore an intact copy of the entire folder made before the upgrade, and keep the upgraded archive separately as well. Removing the bundle leaves the database in its active location and the other local files in the user Library. macOS stores app preferences separately. When upgrading from `0.6.0` to `0.6.1`, the new app identifier requires setting any custom language and appearance again and reconfiguring GitHub, including the token.

To restore a database backup, note the **Current Location** and quit all instances. Move the current `journal.store` and any `journal.store-wal`, `journal.store-shm` and `journal.store-journal` files together to a separate private folder for safekeeping. Copy `journal.store` from the backup to the active location and reopen Dream Atlas.

## 11. Troubleshooting and limits

If `swift` is unavailable or reports an older toolchain, select the correct Xcode installation and check with `swift --version`. Ad hoc signing supports testing on the development Mac. Gatekeeper may restrict a copy transferred to another Mac.

If saving fails, the text stays in the editor. Resolve the error and try again, or copy the text before closing. Save explicitly before quitting the app. Defaults are 160 characters for the title and 256 KiB of UTF-8 for the story. If another instance has the journal open, quit that instance and choose **Try Again**.

The defaults allow 8 images, 128 footnotes and 128 manual tag edits per dream. Each input image can have up to 8 MiB and 20 million pixels. The copy in the journal has a maximum edge of 2,048 pixels, and the caption can have up to 300 characters. Each footnote can use up to 16 KiB of UTF-8. The formatted document has a separate 4 MiB limit, excluding image files. Developers can adjust these limits, margins and paper size in `config/app.config.json`. The default paper size is A4.

Remote AI providers are in the [roadmap](PLAN.md). See the [security model](SECURITY_MODEL.md) for data handled by this version.
