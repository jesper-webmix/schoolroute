# Licenties en bronnen

Geen juridisch advies. Controleer bij een commerciele release de actuele voorwaarden zelf.

| Onderdeel | Bron | Licentie | Kosten |
|---|---|---|---|
| Godot Engine 4.4 | godotengine.org | MIT | gratis, ook commercieel |
| Blender (tool voor modellen) | blender.org | GPL (de tool). Wat je ermee maakt is van jou | gratis |
| Bomen, rotsen, fort, stronk, texturen, lucht (HDRI) | Poly Haven | CC0 (publiek domein, geen naamsvermelding nodig) | gratis, ook commercieel |
| Lettertype Cinzel (titels) | Google Fonts | SIL Open Font License 1.1 | gratis, ook commercieel. Licentietekst: `assets/fonts/OFL-Cinzel.txt` |
| Lettertype Crimson Text (tekst) | Google Fonts | SIL Open Font License 1.1 | idem. Voeg bij een release de OFL-tekst toe |
| Naald- en bladtextuur, dennen, gras, struiken, water, terreinshader | eigen werk (gegenereerd in deze repo) | van het project | gratis |
| Hoofdthema (muziek), `tools/compose_theme.py` | eigen werk (gesynthetiseerd met code) | van het project | gratis |
| Basiskarakter met skelet en animaties, `tools/build_character.py` | eigen werk (gebouwd met Blender-script) | van het project | gratis |
| Wanderfell-skills en abilities | eigen werk | van het project | gratis |

## Later, als we ze gebruiken
- **Mixamo** (karakteranimaties): gratis met een Adobe-account, ook voor commercieel gebruik in games. Niet als losse asset doorverkopen.
- **Muziek**: eigen synthese of een componist. Bij royalty-free bibliotheken eerst de licentie lezen.
- **Unreal Engine 5** (als we later overstappen): gratis tot een omzetgrens, daarna een percentage royalty. Nu niet relevant.

## Bewust niet gebruikt
- GDQuest third-person controller (personage en kunst): CC-BY-NC-SA, niet-commercieel. Niet geschikt voor een commerciele game.
- Mixamo: vereist een Adobe-account.

## Geluid en muziek (eigen werk)
Alle geluiden (`assets/audio/sfx/`, gemaakt met `tools/make_sfx.py`) en beide nummers (`theme.ogg`, `explore.ogg`, gemaakt met `tools/compose_theme.py` en `tools/compose_explore.py`) zijn zelf gesynthetiseerd. Geen externe samples.
