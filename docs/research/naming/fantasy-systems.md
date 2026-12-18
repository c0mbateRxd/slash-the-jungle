# Naming systems research for Slash the Jungle

*Slash the Jungle* puts anime-archetype heroes in a 2.5D side-view jungle where players cut living vines, manage a draining Spore meter, and fight giant root bosses. Right now, [`docs/gdd/00-master.md`](docs/gdd/00-master.md) and [`docs/gdd/03-heroes-summons.md`](docs/gdd/03-heroes-summons.md) mix plain RPG labels (Coins, Gems, Rare through Secret), Japanese-English hero names (Kenta Windstep, Hayate Tidecutter), and botanical terms (Spore, Blood Bloom, Rootborn, Rootking Eon). A unified naming system keeps every currency, zone, boss, upgrade, and attack inside the same world.

## Worldbuilding naming conventions

Strong fantasy and game worlds avoid random letter-mashing by locking three rules before naming anything (retrieved 2026-12-18 from worldbuilding references including hmturnbull.com, worldbuildingworkshop.com, fantasynamegens.com, loreteller.com, and ryanlanz.com):

1. **Phonaesthetics (one sound palette per faction):** Pick allowed consonants and vowels for each group. A flowing culture uses liquids and nasals (`l, r, m, n`), soft fricatives (`v, th, sh`), and open vowels (`a, e, o`) while banning hard initial stops. A rugged or subterranean group uses hard plosives (`k, g, t, d`), back vowels (`o, u`), and heavy endings (`rn, sk`).
2. **Root and morpheme families:** Build a lexicon of 10 to 15 root morphemes plus a small set of prefixes and suffixes. Reusing roots across places and items (for example, `rhiz-` for root or `spor-` for breath/seed) makes unrelated names feel like one language family.
3. **Readability rules:** Keep major names to two or three syllables, avoid apostrophes (use double consonants like `Addun` or `h`-spirants like `Mael` instead of `A'dun` or `Ma'el`), avoid hard-to-say consonant clusters, test plural and possessive forms aloud, and prevent characters in the same scene from starting with the same sound.

## How strong games keep names consistent

Each benchmark game below uses a clear naming rule across its biomes, bosses, items, and progression systems (all sources retrieved 2026-12-18):

| Game | Naming rule | Concrete examples from wikis | Source |
|---|---|---|---|
| Hollow Knight | Evocative two-word English compounds for zones; insect and fungal nouns for bosses and charms | Zones: Greenpath, Fungal Wastes, Deepnest. Bosses: Mantis Lords. Charms: Mark of Pride, Mothwing Cloak | [hollowknight.wiki](https://hollowknight.wiki/), [hollowknight.fandom.com](https://hollowknight.fandom.com/wiki/Hollow_Knight_Wiki) |
| Ori | Nature-poetic biome compounds; short, breathy or creature-driven boss names | Zones: Inkwater Marsh, Ginso Tree, Baur's Reach, Windswept Wastes. Bosses: Howl, Mora, Kwolok, Shriek. Currency: Spirit Light | [ori.fandom.com](https://ori.fandom.com/) |
| Hades | Classical Greek myth names paired with clean English rarity tiers | Biomes: Tartarus, Asphodel, Elysium, Temple of Styx. Bosses: Megaera, Lernean Bone Hydra, Asterius. Boons: Common, Rare, Epic, Heroic, Legendary | [hades.fandom.com](https://hades.fandom.com/) |
| Genshin Impact | One real-world language family per nation/element | Mondstadt (German: "Moon City"), Liyue (Mandarin), Inazuma (Japanese: "lightning"), Sumeru (Sanskrit/Persian/Arabic), Fontaine (French), Natlan (Nahuatl `-tlan`), Snezhnaya (Russian) | [genshin-impact.fandom.com](https://genshin-impact.fandom.com/) |
| Grounded | Literal backyard ecology terms turned into fantasy-scale zones and bosses | Biomes: The Hedge, The Pond, The Upper Yard. Bosses: Hedge Broodmother, Orchid Mantis. Gear: Scythe of Blossoms | [grounded.fandom.com](https://grounded.fandom.com/wiki/Biomes) |
| Terraria | Distinct biome, boss, and color-coded rarity tiers documented as strict system tables | System categories: Biomes, Bosses, Rarity tiers | [terraria.wiki.gg](https://terraria.wiki.gg/wiki/Rarity) |
| Monster Hunter | Ecological descriptors + creature/weapon archetypes | Biomes: Ancient Forest, Wildspire Waste, Guiding Lands. Weapons: 14 fixed classes (Great Sword, Insect Glaive, Charge Blade) | [monsterhunter.fandom.com](https://monsterhunter.fandom.com/) |
| Dead Cells | Grim architectural/biome pairs and punchy weapon nouns | Biomes: Prisoners' Quarters, Astrolab, Infested Shipwreck. Weapons: Panchaku, Gold Digger. Bosses: Hand of the King, The Queen | [deadcells.wiki.gg](https://deadcells.wiki.gg/) |
| Slay the Spire | Concise object/event nouns for relics; strict rarity buckets | Relics: Snecko Eye, Anchor, Coffee Dripper. Tiers: Starter, Common, Uncommon, Rare, Boss, Shop, Event | [slay-the-spire.fandom.com](https://slay-the-spire.fandom.com/) |
| Honkai: Star Rail | Abstract conceptual nouns for Paths and Aeons; titled series for Curios | Paths: Destruction (Nanook), Preservation (Qlipoth), Abundance (Yaoshi). Curios: Sealing Wax of Destruction, The Doctor's Robe | [honkai-star-rail.fandom.com](https://honkai-star-rail.fandom.com/wiki/Honkai:_Star_Rail_Wiki) |

Two patterns stand out for Roblox. First, Roblox DevForum conventions favor clean, space-free internal keys (`Common`, `Legendary`, `Secret`) paired with broad, readable UI currencies (`Coins`, `Gems`, `Crystals`) while saving lore-specific words for progression mechanics (retrieved 2026-12-18 from DevForum Roblox discussions). Second, Genshin Impact and Ori show that splitting sound palettes by role (one language family for heroes, another for the environment) prevents everything from blurring together.

## Botanical, jungle, fungal, and spore vocabulary

Real Latin and Greek plant and mycology roots give a cutting-vines game grounded, non-generic names without inventing unreadable syllables (retrieved 2026-12-18 from digitalatlasofancientlife.org, lacoe.edu, libretexts.org, first-nature.com, and joegardener.com):

| Root | Origin | Meaning | Example real term |
|---|---|---|---|
| `rhiz-` / `rhizo-` | Greek | Root | Rhizome, Mycorrhiza |
| `radix` / `radic-` | Latin | Root | Radicle, Eradicate |
| `spor-` / `sporo-` | Greek | Seed, spore | Sporangium, Megaspore |
| `myc-` / `myco-` | Greek | Fungus, mushroom | Mycelium, Mycology |
| `vitis` | Latin | Vine | Vitis vinifera |
| `scand-` | Latin | Climbing | Scandens |
| `rep-` / `rept-` | Latin | Creeping, crawling | Repens, Reptans |
| `volub-` | Latin | Twining, winding | Volubilis |
| `cirr-` | Latin | Tendril, curl | Cirrhose |
| `phyll-` | Greek | Leaf | Sporophyll |
| `foli-` | Latin | Leaf | Foliage, Bifoliate |
| `dendr-` | Greek | Tree, bush | Dendrochronology |
| `thall-` | Greek | Young shoot, flat plant body | Thallus |
| `scler-` | Greek | Hard | Sclerotium |
| `stipe-` | Latin | Stem, stalk | Stipe |
| `pile-` | Latin | Cap | Pileus |
| `endo-` / `epi-` | Greek | Inside / upon | Endophyte, Epiphytic |

Ecology also supplies sharp action-ready nouns: *canopy*, *understory*, *bough*, *tangle*, *bramble*, *blight*, *rot*, *sap*, *resin*, *thorn*, *bloom*, and *heartwood* (standard English botanical terms; specific game mappings below are original proposals).

## Anime attack and ultimate naming

Shonen anime and Roblox anime games rely on punchy two-word formulas (retrieved 2026-12-18 from gujoanimes.com and anime localization references):

1. **[Element] + [Action/Form]:** *Flame Dragon*, *Thunder Burst*, *Frost Fang*, *Gale Palm*, *Storm Slash*. In our current GDD, hero surnames already use this pattern (*Windstep*, *Sparkfist*, *Frostbow*, *Tidecutter*, *Emberfang*, *Galeblade*).
2. **[Modifier/Image] + [Element]:** *Infernal Flame*, *Absolute Zero*, *Astral Volt*, *Crimson Lotus*.
3. **Japanese-flavoured vs. English:** Anime sources often pair Japanese kanji meaning with spoken English or loanword readings (ateji/furigana). For a global Roblox mobile audience, English two-word attacks (*Tide Arc*, *Volt Dash*, *Star Cleave*) read fastest in 1-second combat popups, while Japanese given names (*Kenta*, *Hayate*, *Kaida*, *Sora*) keep the anime identity intact.

## Three proposed naming systems for Slash the Jungle

Each system below uses 15+ roots, clear syllable and suffix rules, and zero apostrophes.

### System 1: Verdant Blade (botanical-anime hybrid)

* **Sound palette:** Crisp English consonants (`k, t, s, v, b`) paired with open botanical vowels (`a, o, i`) for the jungle, and soft Japanese CV syllables (`ke, mi, ha, so, yo`) for heroes.
* **Root list (16 roots):** `rhiz` (root), `spor` (spore/breath), `myco` (fungus), `vir` (green/vine), `scand` (climb), `cirr` (tendril), `scler` (hard/bark), `thall` (shoot), `phyll` (leaf), `sap` (vital juice), `bri` (thorn/bramble), `vel` (veil/canopy), `kuro` (dark), `kaze` (wind), `rai` (thunder), `sei` (star).
* **Rules:** 2 to 3 syllables max for zones and bosses. Upgrades use `[Noun] + [Tier/Verb]`. Attacks use `[Element] + [Slash/Dash/Field/Shot]`. Suffixes: `-root` or `-maw` for bosses, `-kin` or `-born` for traits, `-shard` or `-pod` for items.

| Category | Sample names |
|---|---|
| Currency | Gold Sap (or Coins) |
| Premium currency | Amber Crystal (or Crystals) / Verdant Gem (or Gems) |
| Energy meter | Spore Gauge |
| Upgrades | Blade Edge, Cut Width, Spore Lung, Root Bane |
| Rarities | Rare, Epic, Legendary, Mythic, Secret, Rootgod |
| Bosses | Briar Maw, Sclerotusk, Myco-Hydra, Heartwood King |
| Zones | Sunlit Verge, Tangle Canopy, Spore Hollow, Deep Rhizome |
| Attacks | Wind Arc, Spark Slam, Frost Lance, Volt Dash, Star Cleave |
| Items | Mega-Pod, Trait Scroll, Sap Vial, Cirrus Charm |
| Events | Blood Bloom, Spore Surge, Golden Canopy |

### System 2: Rhizo-Vex (unified mycological root-tongue)

* **Sound palette:** Earthy liquids and fricatives (`r, l, v, z, sh`) with hard root stops (`k, t, g`) for bosses. No apostrophes; double consonants (`ll, rr, tt`) mark heavy weight.
* **Root list (16 roots):** `rhiz` (root), `rad` (base), `spor` (breath), `myc` (fungus), `vit` (vine), `vol` (coil), `rep` (creep), `stip` (stalk), `pil` (cap), `pell` (skin), `scler` (stone-hard), `dendr` (tree), `carp` (fruit), `anth` (bloom), `endo` (inner), `exo` (outer).
* **Rules:** Strict CVC or CV-CVC structure, 2 to 3 syllables. Zones end in `-ia` or `-um` (`Mycelium`, `Rhizoria`). Bosses use `Scler-` or `Endo-` prefixes plus `-oid` or `-vex`. Items end in `-ule` or `-spore`.

| Category | Sample names |
|---|---|
| Currency | Stipules (or Coins) |
| Premium currency | Carpolite (or Crystals) / Anthogem (or Gems) |
| Energy meter | Spore Breath |
| Upgrades | Vit-Edge, Vol-Sweep, Endo-Lung, Scler-Bite |
| Rarities | Sprout (Rare), Bloom (Epic), Canopy (Legendary), Apex (Mythic), Relic (Secret) |
| Bosses | Sclerovex, Radikorn, Mycodendron, Endorhiz |
| Zones | Exoverge, Vitaria, Sporum, Endodeep |
| Attacks | Gale Coil, Ember Rend, Tide Cleave, Void Spore |
| Items | Megacarp, Pilule, Pell-Scroll, Resin Vial |
| Events | Antho-Bloom, Sclerotide, Exo-Mist |

### System 3: Dual-Register (English-anime heroes vs. Latin-ecology jungle)

* **Sound palette:** Two intentional registers. Heroes and attacks use sharp, high-energy English + Japanese anime syllables (`ka, ry, sh, st, bl`). The jungle, bosses, and hazards use Latin/Greek botanical terms with `-is`, `-us`, and `-a` endings.
* **Root list (16 roots):** `vitis` (vine), `radix` (root), `spora` (spore), `mykes` (fungus), `folium` (leaf), `cirrus` (tendril), `stipes` (stalk), `pileus` (cap), `cortex` (bark), `lignum` (wood), `umbel` (shade), `kaze` (wind), `hibi` (spark), `tsuki` (moon), `raijin` (thunder), `hoshi` (star).
* **Rules:** Heroes keep `[Japanese Given Name] + [Two-Word English Epithet]` (`Kenta Windstep`). Attacks strictly follow `[1-syllable Element] + [1-syllable Verb]` (`Gale Cut`, `Volt Dash`). Jungle zones follow `[Adjective] + [Ecology Noun]` (`Verdant Understory`), and bosses follow `[Latin Root] + [Title]` (`Radix Tyrant`).

| Category | Sample names |
|---|---|
| Currency | Coins |
| Premium currency | Crystals (paid) / Gems (earned) |
| Energy meter | Spore |
| Upgrades | Edge Width, Slash Power, Spore Tank, Vine Bane |
| Rarities | Rare, Epic, Legendary, Mythic, Secret, Rootgod |
| Bosses | Radix Maw, Vitis Sovereign, Cortex Titan, Mykes Lord |
| Zones | Outer Canopy, Tangled Understory, Fungal Sink, Abyssal Rootbed |
| Attacks | Wind Slash, Spark Pound, Frost Piercer, Volt Dash, Star Fall |
| Items | Mega-Pod, Trait Scroll, Cortex Charm, Spore Flask |
| Events | Blood Bloom, Canopy Eclipse, Spore Tide |

## Recommendations for our game

Adopt **System 3 (Dual-Register)** with a few borrowings from **System 1 (Verdant Blade)**. Here is why it fits *Slash the Jungle* best:

1. **Keep the GDD's proven Roblox terms:** Do not rename Coins, Gems, Crystals, Spore, Mega-Pod, Trait Scroll, or the Rare-to-Secret rarity ladder. Roblox players recognize those terms in under a second, and changing them hurts comprehension without adding retention.
2. **Lock the hero and attack register:** Keep the existing Japanese given name + two-word English epithet pattern (`Kenta Windstep`, `Hayate Tidecutter`, `Mirelle Starweaver`) and pair every Ultimate with a strict two-word `[Element] + [Action]` name (`Wind Slash`, `Volt Dash`, `Star Fall`). Before shipping, run each hero name through Google and top Roblox anime wikis as required by [`docs/gdd/03-heroes-summons.md`](docs/gdd/03-heroes-summons.md).
3. **Standardize bosses, zones, and traits with Latin/Greek roots:** Give every zone a two-word `[Descriptor] + [Ecology Noun]` name (*Outer Canopy*, *Tangled Understory*, *Fungal Sink*, *Abyssal Rootbed*) and every root boss a `[Latin/Greek Root] + [Title]` name (*Radix Maw*, *Vitis Sovereign*, *Cortex Titan*, *Rootking Eon*). That cleanly separates the anime heroes from the living jungle they cut through.
