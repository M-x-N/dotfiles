#!/usr/bin/env python3
"""Aide JSON pour le thème et les raccourcis de Cra (appelée par lua/theme/cra.lua).

Le script écrit toujours de façon atomique, garde le fichier précédent en .bak et
refuse de remplacer un fichier qu'il ne sait pas relire.
"""

import json
import os
import stat
import sys
import tempfile


class SyncError(Exception):
    pass


def read_json(path, label):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            return json.load(handle)
    except FileNotFoundError:
        raise SyncError(f"{label} introuvable : {path}")
    except json.JSONDecodeError as exc:
        raise SyncError(f"{label} illisible ({exc}) : {path}")
    except OSError as exc:
        raise SyncError(f"{label} illisible ({exc}) : {path}")


def atomic_write_json(path, data, *, indent=None, backup=True, default_mode=0o600):
    directory = os.path.dirname(path) or "."
    os.makedirs(directory, exist_ok=True)
    mode = None
    if os.path.exists(path):
        try:
            mode = stat.S_IMODE(os.stat(path).st_mode)
        except OSError:
            mode = None
    if indent is None:
        text = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    else:
        text = json.dumps(data, ensure_ascii=False, indent=indent) + "\n"
    fd, tmp = tempfile.mkstemp(prefix="." + os.path.basename(path) + ".tmp-", dir=directory)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(text)
            handle.flush()
            os.fsync(handle.fileno())
        os.chmod(tmp, mode if mode is not None else default_mode)
        if backup and os.path.exists(path):
            backup_path = path + ".bak"
            backup_tmp = os.path.join(directory, "." + os.path.basename(backup_path) + ".tmp-" + str(os.getpid()))
            try:
                with open(path, "rb") as source, open(backup_tmp, "wb") as target:
                    target.write(source.read())
                os.replace(backup_tmp, backup_path)
            finally:
                if os.path.exists(backup_tmp):
                    os.unlink(backup_tmp)
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def is_hex_color(value):
    if not isinstance(value, str) or len(value) != 7 or not value.startswith("#"):
        return False
    return all(char in "0123456789abcdefABCDEF" for char in value[1:])


def validate_cra_theme(theme):
    if not isinstance(theme, dict):
        raise SyncError("palette Cra : objet JSON attendu")
    colors = theme.get("colors")
    if not isinstance(colors, list) or not colors or not all(is_hex_color(color) for color in colors):
        raise SyncError("palette Cra : colors doit être une liste de couleurs #RRGGBB")
    for key in ("intensity", "noise"):
        value = theme.get(key)
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            raise SyncError(f"palette Cra : {key} doit être un nombre")
    if theme.get("appearance") not in ("auto", "light", "dark"):
        raise SyncError("palette Cra : appearance doit être auto, light ou dark")
    for key in ("vibrant", "solid"):
        if key in theme and not isinstance(theme[key], bool):
            raise SyncError(f"palette Cra : {key} doit être un booléen")
    if "accent" in theme and not is_hex_color(theme["accent"]):
        raise SyncError("palette Cra : accent doit être une couleur #RRGGBB")


def apply_theme(argv):
    if len(argv) != 2:
        raise SyncError("usage : apply-theme <sidebar.json> <palette-json>")
    sidebar_path, raw_theme = argv
    try:
        theme = json.loads(raw_theme)
    except json.JSONDecodeError as exc:
        raise SyncError(f"palette Cra illisible ({exc})")
    validate_cra_theme(theme)

    sidebar = read_json(sidebar_path, "sidebar.json de Cra")
    if not isinstance(sidebar, dict) or not isinstance(sidebar.get("spaces"), list):
        raise SyncError("sidebar.json de Cra : structure inattendue (spaces manquant)")
    spaces = sidebar["spaces"]
    if not spaces:
        raise SyncError("sidebar.json de Cra : aucun espace")

    titles = []
    for index, space in enumerate(spaces):
        if not isinstance(space, dict):
            raise SyncError(f"sidebar.json de Cra : espace {index + 1} invalide")
        space["theme"] = dict(theme)
        titles.append(str(space.get("title") or space.get("id") or f"espace {index + 1}"))

    atomic_write_json(sidebar_path, sidebar)
    print(json.dumps({"ok": True, "spaces": titles}, ensure_ascii=False))


ALLOWED_PRIORITIES = {"overrideWebView", "promptAfterConsumedByWebView", "low"}


def validate_overrides(data, label):
    if not isinstance(data, dict):
        raise SyncError(f"{label} : objet JSON attendu (action vers liste de raccourcis)")
    actions = 0
    priorities = 0
    for action, chords in data.items():
        if not isinstance(action, str) or not action:
            raise SyncError(f"{label} : identifiant d'action invalide")
        if not isinstance(chords, list):
            raise SyncError(f'{label} : "{action}" doit être une liste de raccourcis')
        if chords:
            actions += 1
        for chord in chords:
            if not isinstance(chord, dict):
                raise SyncError(f'{label} : raccourci invalide pour "{action}"')
            key = chord.get("key")
            modifiers = chord.get("modifiers")
            if not isinstance(key, str) or not key:
                raise SyncError(f'{label} : "key" invalide pour "{action}"')
            if isinstance(modifiers, bool) or not isinstance(modifiers, int) or modifiers < 0:
                raise SyncError(f'{label} : "modifiers" invalide pour "{action}"')
            priority = chord.get("priority")
            if priority is not None:
                if priority not in ALLOWED_PRIORITIES:
                    raise SyncError(
                        f'{label} : priorité inconnue "{priority}" pour "{action}" '
                        f"(attendu : {', '.join(sorted(ALLOWED_PRIORITIES))})"
                    )
                priorities += 1
    return {"shortcuts": actions, "priorities": priorities}


def sync_keys(argv):
    if len(argv) != 2:
        raise SyncError("usage : sync-keys <source> <keybindings.json de Cra>")
    source_path, dest_path = argv
    source = read_json(source_path, "source des raccourcis")
    counts = validate_overrides(source, "source des raccourcis")
    changed = True
    if os.path.exists(dest_path):
        current = read_json(dest_path, "keybindings.json de Cra")
        validate_overrides(current, "keybindings.json de Cra")
        changed = current != source
    if changed:
        atomic_write_json(dest_path, source)
    print(json.dumps({"ok": True, "changed": changed, **counts}, ensure_ascii=False))


def pull_keys(argv):
    if len(argv) != 2:
        raise SyncError("usage : pull-keys <keybindings.json de Cra> <source>")
    dest_path, source_path = argv
    if os.path.exists(dest_path):
        current = read_json(dest_path, "keybindings.json de Cra")
        counts = validate_overrides(current, "keybindings.json de Cra")
    else:
        current = {}
        counts = {"shortcuts": 0, "priorities": 0}
    changed = True
    if os.path.exists(source_path):
        existing = read_json(source_path, "source des raccourcis")
        validate_overrides(existing, "source des raccourcis")
        changed = existing != current
    if changed:
        atomic_write_json(source_path, current, indent=2)
    print(json.dumps({"ok": True, "changed": changed, **counts}, ensure_ascii=False))


def write_template(argv):
    if len(argv) != 1:
        raise SyncError("usage : write-template <source>")
    path = argv[0]
    changed = not os.path.exists(path)
    if changed:
        atomic_write_json(path, {}, indent=2, backup=False, default_mode=0o644)
    print(json.dumps({"ok": True, "changed": changed}, ensure_ascii=False))


COMMANDS = {
    "apply-theme": apply_theme,
    "sync-keys": sync_keys,
    "pull-keys": pull_keys,
    "write-template": write_template,
}


def main(argv):
    if not argv or argv[0] not in COMMANDS:
        raise SyncError("commande inconnue (attendu : " + ", ".join(COMMANDS) + ")")
    COMMANDS[argv[0]](argv[1:])


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except SyncError as exc:
        sys.stderr.write(str(exc) + "\n")
        sys.exit(1)
