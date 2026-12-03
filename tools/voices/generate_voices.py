#!/usr/bin/env python3
"""Génère les voix des dialogues de l'histoire avec ElevenLabs.

Lit le manifeste des répliques (tools/voices/manifest.json : clé -> {voice, text}) et la distribution
(tools/voices/voices.json : voix du jeu -> voix ElevenLabs), puis écrit assets/voices/<clé>.mp3 pour
chaque réplique qui n'a pas encore de fichier. Le jeu joue ces fichiers ; sans fichier, la réplique
reste simplement sous-titrée.

Le manifeste se remplit en lançant le jeu avec --voice-capture=<fichier> (chaque réplique dite est ajoutée),
par exemple :
    godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=cinematique \
        --voice-capture=$PWD/tools/voices/manifest.json

Clé d'API : variable d'environnement ELEVENLABS_API_KEY (jamais dans le dépôt).

    python3 tools/voices/generate_voices.py --dry-run          # ce qui manque, et combien de caractères
    python3 tools/voices/generate_voices.py --only yanis --max-chars 2000
"""
import argparse
import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
API = "https://api.elevenlabs.io/v1/text-to-speech/{voice_id}?output_format={fmt}"


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def synthesize(key, voice_id, text, cfg, settings):
    body = json.dumps({"text": text, "model_id": cfg["model_id"], "voice_settings": settings}).encode("utf-8")
    req = urllib.request.Request(API.format(voice_id=voice_id, fmt=cfg["output_format"]), data=body, method="POST",
                                 headers={"xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", "replace")
            if e.code in (429, 500, 502, 503) and attempt < 3:
                time.sleep(2 ** (attempt + 1))
                continue
            raise SystemExit("ElevenLabs a refusé la requête (%d) : %s" % (e.code, detail))
        except urllib.error.URLError:
            if attempt < 3:
                time.sleep(2 ** (attempt + 1))
                continue
            raise


CLEAN_FILTER = "highpass=f=90,afftdn=nr=18:nf=-45:tn=1,agate=threshold=0.02:ratio=3:attack=5:release=120,lowpass=f=14000"


def clean_voice(path):
    """Retire le souffle de micro de la voix générée (nécessite ffmpeg ; sans lui le fichier reste tel quel)."""
    import shutil, subprocess
    if not shutil.which("ffmpeg"):
        return
    tmp = path + ".tmp.mp3"
    r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-af", CLEAN_FILTER,
                        "-codec:a", "libmp3lame", "-b:a", "128k", tmp])
    if r.returncode == 0:
        os.replace(tmp, path)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--manifest", default=os.path.join(ROOT, "tools", "voices", "manifest.json"))
    ap.add_argument("--config", default=os.path.join(ROOT, "tools", "voices", "voices.json"))
    ap.add_argument("--out", default=os.path.join(ROOT, "assets", "voices"))
    ap.add_argument("--only", help="voix du jeu à générer (ex. yanis,malo)")
    ap.add_argument("--max-chars", type=int, default=0, help="s'arrêter avant de dépasser ce nombre de caractères")
    ap.add_argument("--dry-run", action="store_true", help="lister sans rien générer")
    ap.add_argument("--force", action="store_true", help="régénérer aussi les répliques qui ont déjà un fichier")
    args = ap.parse_args()

    cfg = load_json(args.config)
    manifest = load_json(args.manifest)
    only = set(args.only.split(",")) if args.only else None
    todo = []
    for key, line in sorted(manifest.items()):
        voice = line["voice"]
        if only and voice not in only:
            continue
        if os.path.exists(os.path.join(args.out, key + ".mp3")) and not args.force:
            continue
        if voice not in cfg["voices"]:
            print("  pas de voix ElevenLabs pour « %s » : %s ignorée" % (voice, key))
            continue
        todo.append((key, voice, line.get("say", line["text"])))   # « say » : texte avec indications d'émotion (eleven_v3)
    total = sum(len(t) for _, _, t in todo)
    print("%d réplique(s) à générer, %d caractères" % (len(todo), total))
    if args.dry_run or not todo:
        return
    api_key = os.environ.get("ELEVENLABS_API_KEY", "")
    if not api_key:
        raise SystemExit("ELEVENLABS_API_KEY n'est pas définie.")
    os.makedirs(args.out, exist_ok=True)
    spent = 0
    for key, voice, text in todo:
        if args.max_chars and spent + len(text) > args.max_chars:
            print("Limite de %d caractères atteinte : arrêt." % args.max_chars)
            break
        v = cfg["voices"][voice]
        settings = dict(cfg.get("defaults", {}))
        settings.update(v.get("settings", {}))
        # « pool » : plusieurs voix humaines, une tirée pour chaque réplique (stable : même réplique, même voix)
        vid = v["pool"][int(hashlib.md5(key.encode()).hexdigest(), 16) % len(v["pool"])] if "pool" in v else v["voice_id"]
        audio = synthesize(api_key, vid, text, cfg, settings)
        path = os.path.join(args.out, key + ".mp3")
        with open(path, "wb") as f:
            f.write(audio)
        clean_voice(path)
        spent += len(text)
        print("  %s (%d car.) : %s" % (key, len(text), text[:70]))
    print("Fait : %d caractères utilisés. Ouvre le projet dans Godot (ou godot --headless --import) pour importer les fichiers." % spent)


if __name__ == "__main__":
    sys.exit(main())
