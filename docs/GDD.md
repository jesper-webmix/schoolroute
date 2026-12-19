# Hollowmarch: Game Design Document (v0.1)

Werktitel. *Marches* zijn grensgebieden; *hollow* is de holte waaruit het kwaad opkomt. Alternatieve namen: Ashenmoor, Eldermark, Thornwake.

## Pijlers
1. **Skyrim-sfeer**: vrije open wereld, ontdekken boven missiemarkers, dungeons plunderen.
2. **MMO-progressie**: races, classes en skills zoals WoW/RuneScape (use-based skills).
3. **Gezelschap**: companions en huurlingen, waaronder een pakezel die je buit draagt.
4. **Eigen wereld**: Tolkien-achtige toon (oude pracht, verval, een sluipende duisternis), maar eigen races, geschiedenis en verhaal. Niet 1:1 LOTR.

## Perspectief en bereik
- Wisselbare 1e/3e persoon (V), zoals Skyrim.
- Singleplayer. Architectuur multiplayer-klaar: game-state gescheiden van input en presentatie, speler-acties als commands, entiteiten met stabiele ID's.

## Details
- Wereld, facties en verhaal: `world-and-story.md`
- Races, classes, gevecht en skills: `races-and-classes.md`
- Items, drops en progressie: `items-and-loot.md`
- Data (engine-onafhankelijk): `../data/*.json`

## Kernsystemen
| Systeem | Kern |
|---|---|
| Races | 5-6 eigen races, elk met passieve bonus en lore |
| Classes | Archetypes (krijger, jager, magier, dief, priester) die skill-bomen sturen, niet beperken |
| Skills | Use-based (RuneScape-stijl): wat je doet, leveld |
| Companions | Pakezel (draagcapaciteit), huurlingen (loon, loyaliteit, rol), later vaste metgezellen met verhaal |
| Quests | Hoofdlijn, factie-lijnen, zij-quests, dungeon-contracten |
| Dungeons | Handgemaakt skelet, procedureel gevuld met loot en vijanden |
| Economie | Handelaars, reparatie, loon voor huurlingen, gewicht en draagcapaciteit |

## Vertical slice (eerste doel)
1 dorp, 1 dungeon, 1 pakezel, 1 quest, character creator met 2-3 races en classes, dag/nacht en weer. Doel: bewijzen dat de loop (reizen, quest, dungeon, buit, terug) leuk is.

## Stappenplan
1. Tech-test: terrein, licht, mist, speler met camerawissel (**gedaan**, `scenes/main.tscn`)
2. Echte assets en materialen, betere terreinshader, water
3. Stats, races, classes, skills (data-gedreven, resources)
4. Inventory, gewicht, pakezel
5. Dialoog en quest-systeem
6. Dorp, dungeon, vijanden en gevecht
7. Character creator

## Graphics-aanpak
Engine is niet de bottleneck, assets zijn dat. Bronnen: Poly Haven (CC0), Quixel/Fab, Kenney, Mixamo (animaties). Stijl: realistisch-geschilderd met sterke belichting, mist en kleurgrading. Blender voor aanpassingen en glTF-export.

## Open vragen
- Naam definitief maken
- Namen van regio's, personages en de Hollow-wezens
- Magie-schoolsysteem en companion-details
- Gevecht: hoe zwaar is combo/dodge (Skyrim-licht of Witcher-actief)

## Nog te verbeteren (opgemerkt bij testen)
- **Het fort** is nu een losse set muren zonder samenhang: het is geen ruine en geen echt fort. Kiezen: (a) een echt ruine met instortingen, puin, begroeiing en ontbrekende stukken, of (b) een samenhangend ommuurd fort met binnenplaats, poort en torens. Stappen: ander plattegrond, puin- en mosassets, binnenruimte, wegen erheen.
- Dennen zijn procedureel en gestileerd, geen scans.
- Speler is een placeholder-capsule.
