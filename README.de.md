# publish-gate

[English](README.md) · [简体中文](README.zh-CN.md) · Deutsch

Ich habe viele kleine Tools und Experimente auf meinem eigenen Rechner. Sie auf GitHub zu stellen ist einfach; sie dort ohne Home-Pfad, E-Mail-Adresse oder halbfertige Lizenzzeile hinzustellen, ist der Teil, bei dem ich immer wieder Fehler gemacht habe. Dieses Repository ist die Checkliste, bei der ich gelandet bin, geschrieben als Skill für einen Coding-Assistenten, plus die zwei Befehle, die sie durchsetzen.

## Was hier drin ist

- `bin/publish-scan` prüft einen Ordner auf Dinge, die nicht öffentlich werden sollten, und beendet sich mit 1, wenn es welche findet.
- `bin/publish-repo` veröffentlicht einen vorbereiteten Ordner als neues Repository. Ohne `--yes` ist es ein Dry Run.
- `skill/SKILL.md` ist der ganze Ablauf: Bestandsaufnahme, ein Ja/Nein pro Repository vom Eigentümer, Arbeit an Kopien, ein unabhängiges Review, der Scan, die Veröffentlichung, der Bericht.
- `templates/` enthält die Review-Anweisungen, die ich einer zweiten Session gebe, die private Notiz, die ich mir neben jedes Repository lege, und eine Beispiel-Deny-List.

## Voraussetzungen

Python 3.9 oder neuer für den Scanner, ohne zusätzliche Pakete. Bash, `git` 2.28 oder neuer und die GitHub CLI `gh` (bereits angemeldet) zum Veröffentlichen. Ich nutze es unter macOS. Linux sollte funktionieren; ausprobiert habe ich es nicht.

## Installation

```
git clone https://github.com/yusongcao2004/publish-gate.git
cd publish-gate
export PATH="$PWD/bin:$PATH"
```

Um den Ablauf als Skill zu nutzen, `skill/SKILL.md` in den Skills-Ordner des eigenen Assistenten kopieren.

## Scan

```
publish-scan path/to/folder
publish-scan path/to/folder --deny deny.txt --exclude NOTE.md
```

Blockierende Funde: private Schlüssel, API-Keys und Tokens in den gängigen Formaten, JSON Web Tokens, Secrets in Anführungszeichen, die Namen wie `password` oder `api_key` zugewiesen sind (Werte, die eindeutig Platzhalter sind, etwa solche mit „example“ oder „fixture“, werden durchgelassen), E-Mail-Adressen, Home-Pfade, Attribution-Trailer in Commits, übrig gebliebene Platzhalter in der Lizenz, alles von der Deny-List und eine fehlende README. Warnungen: IP-Adressen, große Dateien, Symlinks, Dateinamen mit Nicht-ASCII-Zeichen, eine fehlende Lizenz. `--strict` lässt auch Warnungen blockieren.

Die Deny-List ist eine reine Textdatei mit einem privaten Wort pro Zeile, etwa dem echten Namen, einem Kunden, einer Domain. Der Abgleich ignoriert Groß- und Kleinschreibung und schaut auch auf Dateinamen. Diese Datei außerhalb jedes Repositorys aufbewahren. `templates/deny.example.txt` zeigt das Format.

Binärdateien werden nicht übersprungen. Der Scanner zieht den druckbaren Text aus ihnen heraus, wodurch auch eine Adresse in Audio- oder Bild-Metadaten auffällt.

Adressen unter `example.com`, „noreply“-Adressen von Anbietern, Home-Pfade wie `/Users/you/` und die für Dokumentation reservierten IP-Bereiche werden akzeptiert. Secrets werden im Bericht maskiert.

Exit-Status: 0 nichts Blockierendes, 1 blockierende Funde, 2 Bedienungsfehler.

## Veröffentlichen

```
publish-repo path/to/folder --owner your-account --desc "One line" --keep-out NOTE.md
```

Das führt den Scan aus, listet die Dateien auf, die committet würden, und hört auf. Es wird nichts angelegt.

```
export PUBLISH_GATE_NAME="your-account"
export PUBLISH_GATE_EMAIL="12345+your-account@users.noreply.github.com"
publish-repo path/to/folder --owner your-account --desc "One line" --keep-out NOTE.md --yes
```

Mit `--yes` macht es den ersten Commit auf `main` mit genau dieser Identität (die globale Git-Identität wird nie verwendet), legt das Repository mit `gh` an und pusht mit dem Account, bei dem `gh` angemeldet ist. Dateien, die mit `--keep-out` angegeben werden, bleiben auf der Platte und werden über `.git/info/exclude` ausgeschlossen, sodass ihre Namen nicht in einer veröffentlichten `.gitignore` auftauchen. Repositorys sind öffentlich, außer man übergibt `--private`.

Wenn das Anlegen des Repositorys oder der Push fehlschlägt, zum Beispiel weil der Host meldet, dass zu schnell Repositorys angelegt werden, bleibt der lokale Commit erhalten. Später denselben Befehl mit zusätzlichem `--resume` erneut ausführen, dann macht er ab diesem Commit weiter.

Es verweigert die Ausführung, wenn der Scan blockiert, wenn der Ordner schon ein `.git` hat, wenn das Repository schon existiert oder wenn die Commit-Message eine Attribution-Zeile enthält.

## Tests

```
bash tests/run.sh
```

Die Tests laufen offline. Sie bauen ihre Fixtures zur Laufzeit, verwenden einen Ersatz für `gh` und machen Commits nur innerhalb eines temporären Verzeichnisses.

## Grenzen

Der Scanner arbeitet mit Mustern. Eine private Tatsache in normalen Worten, einen Screenshot eines Chats oder das Logo eines Kunden bemerkt er nicht. Dafür sind die Deny-List und das eigene Lesen der Dateien da. Er schaut nur auf die Dateien im Ordner, nicht auf die Git-Historie, also vor dem ersten Commit verwenden. `publish-repo` macht nur erste Commits; es ist kein Release-Tool.

## Lizenz

MIT.
