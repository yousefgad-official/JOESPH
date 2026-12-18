# Privacy

**JOESPH keeps everything on your device.**

- No account. No sign-in. No server.
- No ads, no analytics, no tracking, no crash reporting.
- No network use unless you set up the assistant yourself: see below.
- Your financial records live in a local SQLite database inside the app's private storage.
- Deleting the app, or using *Settings → Delete all data*, removes the records permanently.

## What the app can access

- **Storage**: only the app's own database file, and any file you choose to export.
- **Share sheet**: when you export a CSV, the file is handed to the app you pick. Nothing is sent by JOESPH itself.

## Backups

Backups are files you export and keep yourself, for example in your own cloud
drive. JOESPH never uploads them. An automatic backup keeps its own password in
the platform keystore; *Delete all data* clears that password, but the files
already written stay where you put them and still open with the password you
recorded.

## The AI assistant

The assistant has no built-in provider and sends nothing until you configure one
with your own service URL, model and API key. Once configured, each question you
send goes to that provider, with the last ten messages of the conversation for
context, and the provider bills you on your own key. Nothing else in the app uses
the network.

The key is kept in the platform keystore, not in the database, so it does not
travel in a backup.
