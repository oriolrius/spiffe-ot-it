# Podcast: SPIFFE i SPIRE, identitat de confiança entre OT i IT

| Idioma | Fitxer | Durada | Estat |
|---|---|---|---|
| Català | `ca/podcast-spiffe-ot-it-ca.mp3` | 12 min 11 s | ✅ |
| Castellà | `es/podcast-spiffe-ot-it-es.mp3` | 12 min 40 s | ✅ |
| Anglès | `en/podcast-spiffe-ot-it-en.mp3` | 11 min 55 s | ✅ |

Els MP3 no són al repositori (es regeneren amb `tts.py`). Es publiquen amb el primer article de
la sèrie del blog.

Format: diàleg entre la **Laia** (presentadora) i en **Jordi** (arquitecte de seguretat OT/IT).
Guions: [`ca/guio-ca.md`](ca/guio-ca.md), [`es/guio-es.md`](es/guio-es.md) i [`en/guio-en.md`](en/guio-en.md)
(traduccions fidels del català, mateixos torns).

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
cd podcast
uv run --with requests --with numpy python -I tts.py ca ca/guio-ca.md ca   # o es / en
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
  lletrejades en català (`ema cu te te`). Mapes `PRON_CA`, `PRON_ES` i `PRON_EN` a `tts.py`.
- Final: pausa 0,28 s entre frases, 0,55 s entre torns, `highpass=70`, `loudnorm -16 LUFS`,
  MP3 192 kbps 44,1 kHz.

## Lliçons

- **OmniVoice torna silenci (rms 0) per a frases d'1–2 paraules** ("Exacte.", "Espera.").
  `tts.py` les uneix a la frase següent i rebutja els fragments sense so.
- L'ASR escriu "spifi" per SPIFFE: les 6 frases marcades són soroll de l'ASR, no errors de veu.
- UTMOS sobre un fitxer de 12 min no té sentit (1,99): cal mesurar per fragment.

## Castellà i anglès

- Mateixes veus (Laia i Jordi) en els tres idiomes: OmniVoice clona el timbre i parla l'idioma que
  li demanes (`language=Spanish` / `English`). Així els personatges són els mateixos.
- `PRON_ES`: termes anglesos amb fonemes CMU (com en català) i sigles lletrejades en castellà
  (`eme cu te te`). `PRON_EN`: només SPIFFE, SPIRE, SVID i sigles lletra per lletra.
- La memòria cau de `es`/`en` porta l'idioma a la clau; la de `ca` no canvia.
- Control ASR: 5 frases marcades en castellà i 3 en anglès, totes per "SPIFFE" mal transcrit
  (`pifi`, `Spiffy`): soroll de l'ASR, no errors de veu. Resultats: `es/report.json`, `en/report.json`.
