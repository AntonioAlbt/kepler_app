#!/usr/bin/env python3
# kepler_app: app for pupils, teachers and parents of pupils of the JKG
# Copyright (c) 2026 Antonio Albert

# This file is part of kepler_app.

# kepler_app is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.

# kepler_app is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.

# You should have received a copy of the GNU General Public License
# along with kepler_app.  If not, see <http://www.gnu.org/licenses/>.

# Diese Datei ist Teil von kepler_app.

# kepler_app ist Freie Software: Sie können es unter den Bedingungen
# der GNU General Public License, wie von der Free Software Foundation,
# Version 3 der Lizenz oder (nach Ihrer Wahl) jeder neueren
# veröffentlichten Version, weiter verteilen und/oder modifizieren.

# kepler_app wird in der Hoffnung, dass es nützlich sein wird, aber
# OHNE JEDE GEWÄHRLEISTUNG, bereitgestellt; sogar ohne die implizite
# Gewährleistung der MARKTFÄHIGKEIT oder EIGNUNG FÜR EINEN BESTIMMTEN ZWECK.
# Siehe die GNU General Public License für weitere Details.

# Sie sollten eine Kopie der GNU General Public License zusammen mit
# kepler_app erhalten haben. Wenn nicht, siehe <https://www.gnu.org/licenses/>.

"""
Aktualisiert die Copyright-Zeile im Lizenzkopf aller Dateien anhand der Git-Historie.

  // kepler_app: app for pupils, teachers and parents of pupils of the JKG
  // Copyright (c) <erstes Jahr>-<letztes Jahr> <Hauptautor>, <weitere Autoren>

- Autoren: per `git blame -w -M -C` wird gezählt, wem wie viele (nicht leere)
  Zeilen der Datei gehören; der Lizenzkopf selbst zählt nicht mit. Aufgenommen
  werden alle Autoren mit mindestens --min-share Anteil, absteigend sortiert.
  Der größte Autor wird immer aufgenommen.
- Jahre: Jahr des ersten und letzten Commits, der die Datei geändert hat
  (mit `--follow`, also über Umbenennungen hinweg).
- Namen werden über `.mailmap` vereinheitlicht.
- Commits aus `.git-blame-ignore-revs` (z. B. Massen-Formatierungen oder der
  Commit, der dieses Skript angewendet hat) werden für Autoren und Jahre ignoriert.
- Nur die Copyright-Zeile direkt nach der "kepler_app: ..."-Zeile wird angepasst;
  fremde Copyright-Vermerke (z. B. MIT-Lizenzen übernommener Pakete) bleiben unberührt.

Benutzung (aus beliebigem Verzeichnis im Repo):
  python3 tool/update_copyright.py              # alle Dateien aktualisieren
  python3 tool/update_copyright.py --dry-run    # nur anzeigen
  python3 tool/update_copyright.py --check      # Exit-Code 1, falls etwas veraltet ist
  python3 tool/update_copyright.py --worktree   # uncommittete Änderungen mitzählen
  python3 tool/update_copyright.py --add-missing lib/foo.dart
"""

import argparse
import collections
import datetime
import os
import re
import subprocess
import sys
from pathlib import Path

PROJECT_LINE_RE = re.compile(r"^(?P<prefix>//|#) kepler_app: app for pupils")
COPYRIGHT_RE = re.compile(r"^(?P<prefix>//|#) Copyright \(c\) .*$")
# Dateitypen, denen mit --add-missing ein vollständiger Lizenzkopf gegeben werden kann
SLASH_COMMENT_SUFFIXES = {".dart", ".kt", ".kts", ".swift", ".gradle"}
HEADER_TEMPLATE_FILE = "lib/main.dart"
NOT_COMMITTED_MAIL = "<not.committed.yet>"


def git(*args: str, check: bool = True) -> str:
    res = subprocess.run(["git", *args], capture_output=True, text=True, encoding="utf-8")
    if check and res.returncode != 0:
        sys.exit(f"git {' '.join(args)} fehlgeschlagen:\n{res.stderr}")
    return res.stdout


def load_ignored_revs() -> tuple[set[str], str | None]:
    path = git("config", "--get", "blame.ignoreRevsFile", check=False).strip() or ".git-blame-ignore-revs"
    if not Path(path).is_file():
        return set(), None
    revs = set()
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if line:
            revs.add(git("rev-parse", "--verify", f"{line}^{{commit}}").strip())
    return revs, path


def current_user() -> str:
    name = git("config", "user.name", check=False).strip()
    mail = git("config", "user.email", check=False).strip()
    if not name:
        return "Unbekannt"
    mapped = git("check-mailmap", f"{name} <{mail}>", check=False).strip()
    return re.sub(r"\s*<[^>]*>$", "", mapped) if mapped else name


def header_length(lines: list[str]) -> int:
    """Anzahl der führenden Kommentar-/Leerzeilen (= Lizenzkopf)."""
    i = 0
    while i < len(lines):
        s = lines[i].strip()
        if s and not s.startswith(("//", "#")):
            break
        i += 1
    return i


def blame_shares(path: str, ignore_file: str | None, worktree: bool, me: str) -> collections.Counter:
    args = ["blame", "--line-porcelain", "-w", "-M", "-C"]
    if ignore_file:
        args += ["--ignore-revs-file", ignore_file]
    if not worktree:
        args.append("HEAD")
    out = git(*args, "--", path)

    entries = []  # (autor, zeileninhalt)
    author = mail = None
    for line in out.splitlines():
        if line.startswith("author "):
            author = line[len("author "):]
        elif line.startswith("author-mail "):
            mail = line[len("author-mail "):]
        elif line.startswith("\t"):
            entries.append((me if mail == NOT_COMMITTED_MAIL else author, line[1:]))

    skip = header_length([c for _, c in entries])
    counts = collections.Counter(a for a, c in entries[skip:] if c.strip())
    if not counts:  # Datei besteht nur aus dem Kopf
        counts = collections.Counter(a for a, _ in entries)
    return counts


def year_range(path: str, ignored: set[str], worktree: bool) -> tuple[int, int] | None:
    out = git("log", "--follow", "--use-mailmap", "--format=%H %ad", "--date=format:%Y", "--", path)
    years = [int(y) for h, y in (l.split() for l in out.splitlines() if l) if h not in ignored]
    if worktree:
        # Änderungen nur an der Copyright-Zeile selbst zählen nicht als Bearbeitung.
        changed = subprocess.run(
            ["git", "diff", "--quiet", "-I", r"Copyright .c. ", "HEAD", "--", path]
        ).returncode != 0
        if changed or not years:
            years.append(datetime.date.today().year)
    if not years:
        return None
    return min(years), max(years)


def format_line(prefix: str, years: tuple[int, int], authors: list[str]) -> str:
    y = str(years[0]) if years[0] == years[1] else f"{years[0]}-{years[1]}"
    return f"{prefix} Copyright (c) {y} {', '.join(authors)}"


def pick_authors(counts: collections.Counter, min_share: float) -> list[str]:
    total = sum(counts.values())
    ranked = sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))
    return [a for i, (a, n) in enumerate(ranked) if i == 0 or n / total >= min_share]


def header_template() -> list[str]:
    lines = Path(HEADER_TEMPLATE_FILE).read_text(encoding="utf-8").splitlines()
    return lines[: header_length(lines)]


def main() -> int:
    ap = argparse.ArgumentParser(description="Copyright-Zeilen aus der Git-Historie aktualisieren.")
    ap.add_argument("paths", nargs="*", help="nur diese Dateien/Ordner (Standard: alle getrackten Dateien)")
    ap.add_argument("--dry-run", action="store_true", help="nichts schreiben, nur anzeigen")
    ap.add_argument("--check", action="store_true", help="wie --dry-run, Exit-Code 1 bei Abweichungen")
    ap.add_argument("--worktree", action="store_true",
                    help="uncommittete Änderungen zählen (als aktueller Git-Benutzer, im aktuellen Jahr)")
    ap.add_argument("--min-share", type=float, default=0.10,
                    help="Mindestanteil an Zeilen, um als Autor genannt zu werden (Standard: 0.10)")
    ap.add_argument("--add-missing", action="store_true",
                    help=f"Dateien ({', '.join(sorted(SLASH_COMMENT_SUFFIXES))}) ohne Lizenzkopf "
                         f"den Kopf aus {HEADER_TEMPLATE_FILE} geben")
    ap.add_argument("-v", "--verbose", action="store_true", help="Zeilenanteile pro Autor ausgeben")
    args = ap.parse_args()
    dry = args.dry_run or args.check

    os.chdir(git("rev-parse", "--show-toplevel").strip())
    ignored, ignore_file = load_ignored_revs()
    me = current_user()
    template = header_template() if args.add_missing else None

    files = [f for f in git("ls-files", "-z", "--", *args.paths).split("\0") if f]
    changed, missing = [], []

    for path in files:
        p = Path(path)
        if not p.is_file():
            continue
        try:
            text = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        nl = "\r\n" if "\r\n" in text else "\n"
        lines = text.split(nl)

        proj_idx = next((i for i, l in enumerate(lines[:5]) if PROJECT_LINE_RE.match(l)), None)
        if proj_idx is None:
            if p.suffix in SLASH_COMMENT_SUFFIXES:
                missing.append(path)
            if not (template and p.suffix in SLASH_COMMENT_SUFFIXES):
                continue

        years = year_range(path, ignored, args.worktree)
        if years is None:
            print(f"übersprungen (keine Commits, ggf. --worktree nutzen): {path}", file=sys.stderr)
            continue
        counts = blame_shares(path, ignore_file, args.worktree, me)
        authors = pick_authors(counts, args.min_share)
        if args.verbose:
            total = sum(counts.values())
            shares = ", ".join(f"{a} {n / total:.0%}" for a, n in counts.most_common())
            print(f"  {path}: {shares}")

        if proj_idx is None:
            # vollständigen Kopf aus der Vorlage einfügen
            new_header = [
                format_line("//", years, authors) if COPYRIGHT_RE.match(l) else l for l in template
            ]
            if new_header and new_header[-1].strip():
                new_header.append("")
            new_lines = new_header + lines
            old_line = "(kein Lizenzkopf)"
            new_line = format_line("//", years, authors)
        else:
            prefix = PROJECT_LINE_RE.match(lines[proj_idx]).group("prefix")
            new_line = format_line(prefix, years, authors)
            nxt = proj_idx + 1
            new_lines = list(lines)
            if nxt < len(lines) and COPYRIGHT_RE.match(lines[nxt]):
                old_line = lines[nxt]
                new_lines[nxt] = new_line
            else:
                old_line = "(keine Copyright-Zeile)"
                new_lines.insert(nxt, new_line)

        if new_lines == lines:
            continue
        changed.append(path)
        print(f"{path}\n  - {old_line.strip()}\n  + {new_line.strip()}")
        if not dry:
            with open(p, "w", encoding="utf-8", newline="") as fh:
                fh.write(nl.join(new_lines))

    if missing and not args.add_missing:
        print("\nOhne Lizenzkopf (mit --add-missing ergänzen):", file=sys.stderr)
        for m in missing:
            print(f"  {m}", file=sys.stderr)

    verb = "veraltet" if dry else "aktualisiert"
    print(f"\n{len(changed)} Datei(en) {verb}.")
    if ignore_file:
        print(f"Ignorierte Commits aus {ignore_file}: {len(ignored)}")
    return 1 if args.check and changed else 0


if __name__ == "__main__":
    sys.exit(main())
