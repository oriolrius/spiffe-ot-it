"""Two-voice podcast via local VoiceStudio (OmniVoice). Usage: tts.py <ca|es|en> guio.md outdir"""
import os, sys, re, json, hashlib, io, wave, subprocess, unicodedata, pathlib, difflib
import numpy as np, requests

API = os.environ.get("VOICESTUDIO_URL", "http://127.0.0.1:3900")
# VoiceStudio profile ids of the two voices (your own instance has other ids)
# Per language: (VOICE_LAIA default, VOICE_JORDI default, num_step, min ASR score). Env vars VOICE_LAIA / VOICE_JORDI override.
# ca/en: the Catalan voices (they sound good in English). es: native Spanish voices.
CFG = {"ca": ("a9d8d5cd", "373a221a", None, 0.80), "en": ("a9d8d5cd", "373a221a", None, 0.80),
       "es": ("9fb9f493", "989b6b3a", 32, 0.90)}
SR = 24000
PRON_CA = [  # applied to TTS text only; ASR check uses the original text
    (r"\bSPIFFE ID\b", "[S P IH1 F IY0] [AY1 D IY1]"),
    (r"\bSPIFFE\b", "[S P IH1 F IY0]"), (r"\bspiffe\b", "[S P IH1 F IY0]"),
    (r"\bSPIRE\b", "[S P AY1 ER0]"), (r"\bSVID\b", "[EH1 S V IH0 D]"),
    (r"\bworkloads\b", "[W ER1 K L OW2 D Z]"), (r"\bworkload\b", "[W ER1 K L OW2 D]"),
    (r"\bgateways\b", "[G EY1 T W EY2 Z]"), (r"\bgateway\b", "[G EY1 T W EY2]"),
    (r"\bbrokers\b", "[B R OW1 K ER0 Z]"), (r"\bbroker\b", "[B R OW1 K ER0]"),
    (r"\btrust domain\b", "[T R AH1 S T] [D OW0 M EY1 N]"), (r"\btrust bundle\b", "[T R AH1 S T] [B AH1 N D AH0 L]"),
    (r"\bKubernetes\b", "[K UW2 B ER0 N EH1 T IY0 Z]"), (r"\bEnvoy\b", "[EH1 N V OY0]"),
    (r"\bCloud Native Computing Foundation\b", "[K L AW1 D] [N EY1 T IH0 V] [K AH0 M P Y UW1 T IH0 NG] [F AW0 N D EY1 SH AH0 N]"),
    (r"\bWorkload API\b", "[W ER1 K L OW2 D] a pe i"),
    (r"\bAPIs\b", "a pe is"), (r"\bAPI\b", "a pe i"),
    (r"\bMQTT\b", "ema cu te te"), (r"\bmTLS\b", "ema te ela essa"), (r"\bTLS\b", "te ela essa"),
    (r"\bOPC UA\b", "o pe ce u a"), (r"\bPLC\b", "pe ela ce"), (r"\bOT\b", "o te"), (r"\bIT\b", "i te"),
    (r"\bX\.509\b", "ics cinc-cents nou"), (r"\bJWT\b", "jota dobleve te"), (r"\bTPM\b", "te pe ema"),
    (r"\bDMZ\b", "de ema zeta"), (r"\btoken\b", "tòquen"), (r"\bsocket\b", "sòquet"),
    (r"\bpod\b", "[P AA1 D]"), (r"\bPurdue\b", "[P ER0 D UW1]"), (r"\bModbus\b", "[M AA1 D B AH0 S]"),
]
_EN_TERMS = PRON_CA[:15]  # English terms with CMU phonemes (SPIFFE ... Envoy)
PRON_ES = _EN_TERMS + [
    (r"\bCloud Native Computing Foundation\b", "[K L AW1 D] [N EY1 T IH0 V] [K AH0 M P Y UW1 T IH0 NG] [F AW0 N D EY1 SH AH0 N]"),
    (r"\bWorkload API\b", "[W ER1 K L OW2 D] a pe i"), (r"\bAPIs\b", "a pe is"), (r"\bAPI\b", "a pe i"),
    (r"\bMQTT\b", "eme cu te te"), (r"\bmTLS\b", "eme te ele ese"), (r"\bTLS\b", "te ele ese"),
    (r"\bOPC UA\b", "o pe ce u a"), (r"\bPLC\b", "pe ele ce"), (r"\bOT\b", "o te"), (r"\bIT\b", "i te"),
    (r"\bX\.509\b", "equis quinientos nueve"), (r"\bJWT\b", "jota uve doble te"), (r"\bTPM\b", "te pe eme"),
    (r"\bDMZ\b", "de eme zeta"), (r"\bpod\b", "[P AA1 D]"), (r"\bPurdue\b", "[P ER0 D UW1]"), (r"\bModbus\b", "[M AA1 D B AH0 S]"),
]
PRON_EN = [
    (r"\bSPIFFE\b", "[S P IH1 F IY0]"), (r"\bspiffe\b", "[S P IH1 F IY0]"), (r"\bSPIRE\b", "[S P AY1 ER0]"),
    (r"\bSVIDs?\b", "[EH1 S V IH0 D]"), (r"\bX\.509\b", "X five oh nine"), (r"\bmTLS\b", "M T L S"),
    (r"\bMQTT\b", "M Q T T"), (r"\bOPC UA\b", "O P C U A"), (r"\bPLCs\b", "P L Cs"), (r"\bPLC\b", "P L C"),
    (r"\bOT\b", "O T"), (r"\bIT\b", "I T"), (r"\bJWT\b", "J W T"), (r"\bTPM\b", "T P M"),
]
LANGS = {"ca": ("Catalan", PRON_CA), "es": ("Spanish", PRON_ES), "en": ("English", PRON_EN)}
LANG = "ca"
def voices():
    c = CFG[LANG]; return {"LAIA": os.environ.get("VOICE_LAIA", c[0]), "JORDI": os.environ.get("VOICE_JORDI", c[1])}
PAUSE_SENT, PAUSE_TURN = 0.28, 0.55

def tts_text(s):
    for a, b in LANGS[LANG][1]: s = re.sub(a, b, s)
    if LANG == "es": s = s.replace(": ", ", ")  # OmniVoice drops the clause after a colon
    return s

def norm(s):
    s = unicodedata.normalize("NFD", s.lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z0-9 ]+", " ", s).split()

def score(ref, hyp):
    return difflib.SequenceMatcher(None, norm(ref), norm(hyp)).ratio()

def gen(text, voice, seed):
    r = requests.post(f"{API}/generate", files={k: (None, str(v)) for k, v in
        dict(text=text, profile_id=voice, language=LANGS[LANG][0], seed=seed,
             **({"num_step": CFG[LANG][2]} if CFG[LANG][2] else {})).items()}, timeout=600)
    r.raise_for_status(); return r.content

def asr(wav):
    r = requests.post(f"{API}/v1/audio/transcriptions", files={"file": ("a.wav", wav)},
                      data={"language": LANG, "model": "whisper-1"}, timeout=300)
    r.raise_for_status(); return r.json()["text"]

def pcm(wav):
    with wave.open(io.BytesIO(wav)) as w:
        assert w.getframerate() == SR, w.getframerate()
        return np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768

def main(script, out):
    out = pathlib.Path(out); cache = out / "cache"; cache.mkdir(parents=True, exist_ok=True)
    turns = re.findall(r"^(LAIA|JORDI): (.+)$", open(script).read(), re.M)
    report, parts = [], []
    for ti, (who, txt) in enumerate(turns):
        sents = []  # OmniVoice returns silence for 1-2 word inputs: merge them into the next sentence
        for s in [s for s in re.split(r"(?<=[.?!])\s+", txt.strip()) if s]:
            if sents and len(sents[-1].split()) < 4: sents[-1] += " " + s
            else: sents.append(s)
        for si, s in enumerate(sents):
            t = tts_text(s); V = voices(); key = hashlib.sha1(({"ca": f"{who}|{t}", "en": f"{LANG}|{who}|{t}"}.get(LANG) or f"{LANG}|{V[who]}|{CFG[LANG][2]}|{who}|{t}").encode()).hexdigest()[:16]
            f, meta = cache / f"{key}.wav", cache / f"{key}.json"
            if not f.exists():
                best = None
                for seed in ((11, 23, 37, 53) if LANG != "es" else (11, 23, 37, 53, 71, 89)):
                    wav = gen(t, V[who], seed); hyp = asr(wav); sc = score(s, hyp)
                    dur = len(pcm(wav)) / SR; wps = len(s.split()) / max(dur, 0.1)
                    rms = float(np.sqrt((pcm(wav) ** 2).mean()))
                    ok = sc >= CFG[LANG][3] and 1.2 <= wps <= 4.5 and rms > 0.01
                    if best is None or (ok, sc) > (best[0], best[1]): best = (ok, sc, wav, hyp, seed, dur)
                    if ok: break
                f.write_bytes(best[2])
                meta.write_text(json.dumps(dict(who=who, text=s, tts=t, hyp=best[3], score=round(best[1], 3),
                                                ok=best[0], seed=best[4], dur=round(best[5], 2)), ensure_ascii=False))
            m = json.loads(meta.read_text()); report.append(m)
            print(f"{ti:03d}.{si:02d} {who:5s} {m['score']:.2f} {'OK ' if m['ok'] else 'BAD'} {s[:70]}", flush=True)
            a = pcm(f.read_bytes())
            parts.append(a); parts.append(np.zeros(int(SR * (PAUSE_SENT if si < len(sents) - 1 else PAUSE_TURN)), np.float32))
    audio = np.concatenate(parts)
    raw = out / "raw.wav"
    with wave.open(str(raw), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(audio, -1, 1) * 32767).astype(np.int16).tobytes())
    (out / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=1))
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(raw), "-af",
                    "highpass=f=70,loudnorm=I=-16:TP=-1.5:LRA=11", "-ar", "44100", "-ac", "1",
                    "-c:a", "libmp3lame", "-b:a", "160k", str(out / f"podcast-spiffe-ot-it-{LANG}.mp3")], check=True)
    bad = [r for r in report if not r["ok"]]
    print(f"DONE {len(audio)/SR:.0f}s, {len(report)} sentences, {len(bad)} flagged")

if __name__ == "__main__":
    LANG = sys.argv[1]; assert LANG in LANGS, LANG
    main(*sys.argv[2:4])
