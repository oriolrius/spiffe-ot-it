# Podcast: SPIFFE i SPIRE, identitat de confiança entre OT i IT

| Idioma | Fitxer | Durada | Estat |
|---|---|---|---|
| Català | `ca/podcast-spiffe-ot-it-ca.mp3` (no publicat encara; es regenera amb `tts.py`) | 12 min 11 s | ✅ |
| Castellà | — | — | 🔲 fase futura |
| Anglès | — | — | 🔲 fase futura |

Format: diàleg entre la **Laia** (presentadora) i en **Jordi** (arquitecte de seguretat OT/IT).
Guió: [`ca/guio-ca.md`](ca/guio-ca.md).

## D'on surt

1. Un fil de ChatGPT compartit (`chatgpt.com/share/6b0efd72-…`) on ChatGPT havia fet un podcast
   amb eSpeak: la veu era robòtica i inservible.
2. **Lightpanda** no veu el contingut (només la pantalla de login).
3. **curl_cffi** (`impersonate="chrome"`) rep l'HTML amb els missatges dins d'un JSON:
   [`tools/fetch.py`](tools/fetch.py) + [`tools/extract.py`](tools/extract.py) →
   [`source/chatgpt-thread.md`](source/chatgpt-thread.md).
4. El guió i l'MP3 de ChatGPT eren a `sandbox:/mnt/data/…`: **no es poden baixar**. El guió
   d'aquí és nou, escrit de zero.

## Com es genera

```bash
cd podcast/ca
uv run --with requests --with numpy python -I tts.py guio-ca.md .
```

- Motor: **[VoiceStudio](https://github.com/debpalash/VoiceStudio) en local** (port 3900, variable
  `VOICESTUDIO_URL`), motor OmniVoice, `POST /generate` amb `profile_id`.
- Veus:
  - Laia = un perfil *clone* de veu femenina catalana (variable `VOICE_LAIA`), triada en una prova a cegues.
  - Jordi = `podcast-expert-ca` (variable `VOICE_JORDI`): veu dissenyada amb OmniVoice
    (`instruct="male, middle-aged, low pitch"`, llavor 7, UTMOS 3,82, F0 144 Hz) i desada com a
    perfil *clone* perquè no canviï entre frases. Les mostres de prova no són al repositori.
- Una petició per frase, amb memòria cau (`cache/`, clau = veu + text).
- Control: cada frase passa per l'ASR de VoiceStudio (`/v1/audio/transcriptions`, `ca`). Si la
  similitud amb el text < 0,80, si la velocitat no és normal o si el so és silenci, es torna a
  generar amb una altra llavor (fins a 4). Resultat: [`ca/report.json`](ca/report.json).
- Pronúncia: termes anglesos amb fonemes CMU entre claudàtors (`[S P IH1 F IY0]`), sigles
  lletrejades en català (`ema cu te te`). Mapa `PRON` a `tts.py`.
- Final: pausa 0,28 s entre frases, 0,55 s entre torns, `highpass=70`, `loudnorm -16 LUFS`,
  MP3 192 kbps 44,1 kHz.

## Lliçons

- **OmniVoice torna silenci (rms 0) per a frases d'1–2 paraules** ("Exacte.", "Espera.").
  `tts.py` les uneix a la frase següent i rebutja els fragments sense so.
- L'ASR escriu "spifi" per SPIFFE: les 6 frases marcades són soroll de l'ASR, no errors de veu.
- UTMOS sobre un fitxer de 12 min no té sentit (1,99): cal mesurar per fragment.

## Fases futures (es, en)

1. Traduir `ca/guio-ca.md` → `es/guio-es.md`, `en/guio-en.md`.
2. Veus natives per idioma (una femenina i una masculina per idioma).
3. Adaptar `PRON` (en anglès sobren els fonemes CMU; en castellà, sigles en castellà).
