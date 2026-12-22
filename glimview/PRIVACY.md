# Privacy

GlimView processes images on the Mac that opens them.

- The app has no account, telemetry, advertising, cloud sync or image upload.
- It checks for a new version at every launch, once a day while it stays open, and when you choose **Check for Updates…**. It asks `glimview.web.app` for the list of versions, and downloads an update from GitHub only after you agree to install it. These requests carry no images, file names or identifiers. As with any request, the server sees your network address and the app version.
- It reads the files you open and lists the supported files in the same folder, so you can browse them. Nearby files are decoded in advance to make this faster. Images stay in memory for the current session. There is no image library or preview cache on disk.
- It never copies, edits or renames your files. It moves a file to the Trash only when you ask for it.
- For a `.sketch` document it runs `/usr/bin/unzip` from macOS, without a shell, to read the preview stored in the document.

Questions: daniwan.apps@gmail.com
