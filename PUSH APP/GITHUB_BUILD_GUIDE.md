# PUSH APP - Build Instructions

## Was ist das hier?

Dieses Repository enthält den Quellcode für PUSH APP.
Mit GitHub Actions wird automatisch eine .dmg Datei erstellt.

## Wie bekomme ich die .dmg?

### 1. Repository erstellen
- Gehe zu https://github.com/new
- Repository Name: `PUSH-APP`
- Klicke "Create repository"

### 2. Dateien hochladen
- Lade ALLE Dateien aus diesem Ordner in dein GitHub Repository hoch
- Oder nutze Git: `git init && git remote add origin ...`

### 3. Build starten
- Gehe in deinem Repository auf den **"Actions"** Tab
- Klicke auf den Workflow "Build PUSH APP"
- Klicke auf **"Run workflow"**
- Wähle Format: **dmg**
- Klicke **"Run workflow"**

### 4. DMG herunterladen
- Nach ~3-5 Minuten ist der Build fertig
- Klicke auf den grünen Haken beim Workflow Run
- Unter "Artifacts" findest du **PUSH_APP_Build**
- Klicke darauf → Download!

### 5. App installieren
- Öffne die gedownloadete .dmg Datei
- Ziehe die App in den Programme-Ordner
- **Fertig!**

---

## Hilfe bei Problemen

**"App kann nicht geöffnet werden"**
→ Rechtsklick auf App → "Öffnen" → Bestätigen

**Workflow fehlgeschlagen?**
→ Schau in die Log-Datei des Workflow Runs für Fehlermeldungen