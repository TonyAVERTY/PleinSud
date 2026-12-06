#!/usr/bin/env python3
"""Lance les tests automatiques de Plein Sud (Godot en mode headless) et résume le résultat.

Usage :
    python3 tools/tests/run_all.py                 # tous les modes headless
    python3 tools/tests/run_all.py dette commerces # seulement ceux-là
    python3 tools/tests/run_all.py --list          # liste des modes et de leur catégorie
    python3 tools/tests/run_all.py -j 4 --timeout 300

Variables : GODOT = chemin de l'exécutable (défaut : « godot » dans le PATH).
Code de sortie : 0 si tout passe, 1 sinon. Un mode passe si le jeu affiche « == résultat <mode> : OK »
et qu'aucune erreur de script (SCRIPT ERROR / Parse Error) n'apparaît dans sa sortie.
Les modes qui ont besoin d'une vraie fenêtre (captures, films, mesures, manette physique) sont ignorés en headless.
"""
import argparse
import concurrent.futures as cf
import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GODOT = os.environ.get("GODOT", "godot")

# Modes qui demandent une fenêtre ou un rendu réel (captures, films, mesures de performance, sondes d'affichage…).
# jauge, pnj, refonte, refonte2, tirs_vue, anims, arme : bloqués plus de 10 minutes en headless (rendu attendu) ;
# affichage : teste le plein écran, qui n'existe pas sans fenêtre. À lancer en fenêtre.
NEEDS_WINDOW = re.compile(r"^(shots|film|perf|icones|finshots|doorshot|weedshot|zones|captures|sonde_|videocheck|pluie$|auto_reel|clicks$|fenetre|parcours_manette|photo_yanis|fps|jauge$|pnj$|refonte|tirs_vue|anims$|arme$|affichage$)")
# Modes qui chronomètrent des déplacements en temps réel : lancés seuls, après les autres (la charge de la machine les fausserait).
SERIAL = {"collisions", "concert"}
# Modes connus pour échouer de temps en temps (foule et passants aléatoires) : relancés une fois avant d'être déclarés en échec.
FLAKY = {"concert", "collisions", "quartiers", "violence", "minute_gares"}

# Modes en plusieurs processus qui se passent le relais par la sauvegarde (même dossier de données) :
# chaque étape = (scène, arguments, mode). « menu » = scène par défaut (menu principal).
SEQUENCES = {
    "persist": [("menu", [], "menu1"), ("main", ["--slot=2"], "persist1"), ("main", ["--slot=2"], "persist2")],
    "parcours": [("menu", [], "parcours0"), ("main", ["--slot=3"], "parcours1"), ("main", ["--slot=3"], "parcours2")],
    "reveil": [("main", ["--slot=3"], "reveil1"), ("main", ["--slot=3"], "reveil2")],
    "carte": [("main", [], "carte"), ("main", ["--slot=3"], "carte2")],
    "missions": [("main", [], "missions"), ("main", ["--slot=3"], "missions2")],
    "ancienne": [("main", [], "ancienne1"), ("main", ["--slot=3"], "ancienne2")],
}
# Modes joués dans la scène du menu principal (pas dans la partie).
MENU_MODES = ["pad_menu", "creation"]
# Scène de démonstration artistique (indépendante du jeu) : contrôle de construction en headless.
DEMO_MODES = ["demo_art"]
PART_OF_SEQUENCE = {m for steps in SEQUENCES.values() for (_, _, m) in steps}
ERR = re.compile(r"SCRIPT ERROR|Parse Error|Invalid access|Invalid call|Cannot infer|Identifier not|Nonexistent function")


def modes():
    src = (ROOT / "scripts" / "autotest.gd").read_text(encoding="utf-8")
    return re.findall(r'^\t\t"([a-z_0-9]+)":\s*$', src, re.M)


def run_one(mode, timeout, extra=(), scene="main", data=None):
    # data : dossier de données isolé (XDG_DATA_HOME) : deux tests lancés en parallèle ne partagent jamais leurs sauvegardes.
    if scene == "demo":
        cmd = [GODOT, "--headless", "--path", str(ROOT), "scenes/demo_art.tscn", "--", "--test-sandbox", "--demo-check"]
    else:
        cmd = [GODOT, "--headless", "--path", str(ROOT)] + (["scenes/main.tscn"] if scene == "main" else []) + ["--", "--test-sandbox", *extra, f"--autotest={mode}"]
    env = dict(os.environ)
    if data:
        Path(data).mkdir(parents=True, exist_ok=True)
        env["XDG_DATA_HOME"] = str(data)
    t0 = time.time()
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, encoding="utf-8", errors="replace", env=env)
        out = (p.stdout or "") + (p.stderr or "")
        code = p.returncode
    except subprocess.TimeoutExpired as e:
        out = ((e.stdout or b"").decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")) + "\nDÉLAI DÉPASSÉ"
        code = -1
    dt = time.time() - t0
    fails = [l.strip() for l in out.splitlines() if "ECHEC" in l]
    errs = [l.strip() for l in out.splitlines() if ERR.search(l)]
    ok = bool(re.search(r"== résultat %s : OK" % re.escape(mode), out)) and not errs and code == 0
    return {"mode": mode, "ok": ok, "secs": dt, "fails": fails, "errs": errs, "out": out, "timeout": code == -1}


def run_group(mode, timeout, tmp):
    data = Path(tmp) / mode
    if mode in SEQUENCES:
        agg = {"mode": mode, "ok": True, "secs": 0.0, "fails": [], "errs": [], "out": "", "timeout": False}
        for scene, extra, m in SEQUENCES[mode]:
            r = run_one(m, timeout, extra, scene, data)
            agg["secs"] += r["secs"]
            agg["fails"] += [f"[{m}] {l}" for l in r["fails"]]
            agg["errs"] += [f"[{m}] {l}" for l in r["errs"]]
            agg["out"] += f"\n##### {m}\n" + r["out"]
            agg["timeout"] = agg["timeout"] or r["timeout"]
            if not r["ok"]:
                agg["ok"] = False
                break
        return agg
    r = run_one(mode, timeout, (), "demo" if mode in DEMO_MODES else ("menu" if mode in MENU_MODES else "main"), data)
    if not r["ok"] and mode in FLAKY:
        r2 = run_one(mode, timeout, (), "main", Path(tmp) / (mode + "_2"))
        r2["secs"] += r["secs"]
        if r2["ok"]:
            r2["mode"] = mode + " (2e essai)"
        return r2
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("modes", nargs="*")
    ap.add_argument("-j", "--jobs", type=int, default=3)
    ap.add_argument("--timeout", type=int, default=300)
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--all", action="store_true", help="inclure aussi les modes qui demandent une fenêtre")
    ap.add_argument("--logs", default="", help="dossier où écrire la sortie complète des modes en échec")
    a = ap.parse_args()
    every = modes()
    if a.list:
        for m in every:
            print(("fenêtre  " if NEEDS_WINDOW.search(m) else "headless ") + m + "")
        return 0
    every = [m for m in every if m not in PART_OF_SEQUENCE or m in SEQUENCES] + [s for s in SEQUENCES if s not in every]
    chosen = a.modes or [m for m in every if a.all or not NEEDS_WINDOW.search(m)]
    if not a.modes:
        chosen += [m for m in MENU_MODES + DEMO_MODES if m not in chosen]
    skipped = [m for m in every if m not in chosen]
    import tempfile
    tmp = tempfile.mkdtemp(prefix="plein_sud_tests_")
    t0 = time.time()
    results = []
    def show(r):
        results.append(r)
        print(("  OK     " if r["ok"] else "  ECHEC  ") + f"{r['mode']:<28} {r['secs']:5.1f} s", flush=True)

    parallel = [m for m in chosen if m not in SERIAL]
    with cf.ThreadPoolExecutor(max_workers=max(1, a.jobs)) as ex:
        futs = {ex.submit(run_group, m, a.timeout, tmp): m for m in parallel}
        for f in cf.as_completed(futs):
            show(f.result())
    for m in [m for m in chosen if m in SERIAL]:
        show(run_group(m, a.timeout, tmp))
    bad = [r for r in results if not r["ok"]]
    for r in sorted(bad, key=lambda r: r["mode"]):
        print(f"\n--- {r['mode']}" + (" (délai dépassé)" if r["timeout"] else ""))
        for l in (r["fails"] + r["errs"])[:8]:
            print("   ", l)
        if a.logs:
            Path(a.logs).mkdir(parents=True, exist_ok=True)
            (Path(a.logs) / f"{r['mode']}.log").write_text(r["out"], encoding="utf-8")
    print(f"\n{len(results) - len(bad)} réussis, {len(bad)} en échec, {len(skipped)} ignorés (fenêtre requise) en {time.time() - t0:.0f} s")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
