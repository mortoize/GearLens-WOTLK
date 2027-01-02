## 0.18.15-RC2 — 2027-01-02

Read every occupied gear slot on a cold score pass. Retry unresolved target data with bounded, identity-checked work. Keep GearScore and GLS independent.

## 0.18.15-RC1 — 2027-01-02

- Reuse a successful item level lookup within one tooltip work slice. Preserve item metadata fallback and retry missing levels. Add optional aggregate Lua Lab counters.

## 0.18.14 — 2027-01-02

- Stable release based on 0.18.14-RC1. Includes the tested addon behavior with updated version metadata and installation links.

## 0.18.14-RC1 — 2027-01-02

- Separate learned ranks from planned points. Check the displayed preview before learning, prevent duplicate submissions and recognize delayed confirmations. Unknown glyphs no longer block manual talent learning.

## 0.18.11-RC1 - 2026-12-17

## 0.18.13-RC1 — 2026-12-26

- Recover only recognized legacy Talent UI saved tables while preserving the original data. Add bounded local allocation diagnostics and context/preview/CVar guards; never retry or reset talents automatically.
- Actual source/installer transition tests run on Lua 5.1 and LuaJIT. Native gameplay acceptance remains separate.

## 0.18.12-RC1 — 2026-12-26

- Repair audited Hungarian authoring text; preserve original English game names, technical tokens and user/native data.
- Verify actual locale routes in Lua 5.1 and LuaJIT; reject stale reviewed translations and invalid extraction bindings where a catalog is used.
- Native rendering and live raid/server acceptance remain separate.

- Adapt EC navigation and topic pages to ElvUI 7; retain setting owners and operational controls.
- Reviewed core: 2026.12.17-Mortoize-RC4; capability-based fallback. Native acceptance pending.

## 0.18.10-RC1

ElvUI7 cohort adapters and compatibility documentation. Ingame acceptance pending.

## 0.18.8-RC4 - 2026-12-14

Adds mandatory Lua 5.1 and LuaJIT 2.1 compiler checks for installer Lua and inline XML scripts, with separate per-function constant budgets and required compiler backends. Existing gameplay behavior, data ownership and runtime compatibility contracts are preserved. This release carries the accepted compatibility task's build safeguards; no new native raid/server or quantitative performance acceptance is claimed.

## 0.18.8-RC3 - 2026-12-12

Requires verified native capture before GS/GLS calculation and compatibility exports, preventing incomplete/transmog inputs from becoming certain low scores. Reuses retained verified outsider scores without another inspect. Reuses uncertain partial GLS labels briefly for display only, without publishing shared metrics or native-note evidence. Input/profession/quality changes and expiry revalidate the result. GS/GLS formulas are unchanged. RC of the installed 2026-12-12 repairs. Portable Lua 5.1 product and actual-installer integration checks are required; native mouseover/server/FPS/raid/combat/taint acceptance remains pending. No new native performance claim.

## 0.18.8-RC2 (2026-12-12, local candidate)

The GearScore compatibility API also reuses verified retained foreign snapshots without issuing another inspect.

## 0.18.8-RC1 (2026-12-12, local candidate)

Reuse partial score labels briefly without publishing uncertain metrics; preserve native quality and actual score formulas.

## 0.18.7-RC1 (2026-12-12, local candidate)

GS/GLS providers, compatibility tuple and group ranking reject unconfirmed native appearance input.

## 0.18.6-RC1 - 2026-12-11

Reuses immutable ranking content inputs across timestamp-only replies and slices the unchanged member ranking calculation in its own bounded coroutine. GS/GLS formulas, current comparison freshness, native callbacks and error/ownership behavior remain intact. Host callback peaks are lower, with more modeled ticks and increased total wait/cost; native full latency and frame acceptance remain pending. RC release of the previously installed performance candidate PerformanceS43_20261211_1. The user reports that all installed changes look good in game after the S53 deployment. Quantitative native performance and full raid/combat/server acceptance are separate; no blanket FPS or CPU improvement is claimed.

## 0.18.5 - 2026-12-09

Stable release of the latest maintained 0.18.4-RC10 candidate, with audited documentation and installer metadata. Original-WotLK APIs, storage ownership, protocols and optional capability contracts are preserved; addon release labels may differ. Required interoperability and product regressions are rerun for this release. Native server/raid/render acceptance is documented separately.

## 0.18.4-RC10 — 2026-12-09 (local, unpublished)

Stat-aware Resto Shaman SP/Haste advice, explicit healing task, measured MM/Enhancement/Assassination reference derivatives, mechanical Strength/AP floors, optional profession/movement enchant policy, and front-facing tank Expertise beyond the dodge threshold. Preserve mandatory caps and locked-plan semantics. Correct Vitality to9% and Veteran Stamina to3%; character formula6 and advice revision2 invalidate old calculations. [Calculation methods and limits](docs/STAT_CALCULATIONS.md). Offline regressions and native-client acceptance remain separate. No GitHub publication.

## 0.18.4-RC9 (local candidate)

Unified product display colors in configuration, runtime headings and addon labels; preserve original names, locales and profile fonts.

Validation: portable Lua 5.1 and product CI; native-client rendering remains separate.

## 0.18.4-RC8 — 2026-12-09 (local RC)

Hungarian terminology and help corrections; preserve English WoW terms and multilingual aliases. Bound addon-owned button captions without changing the profile font. Existing gameplay/data/protocol contracts remain unchanged. Offline checks and native-client acceptance are separate.

## 0.18.4-RC7 - GLT1 export bounds (release candidate)

Reject empty/oversized or invalid converted metadata and payloads exceeding the existing decoder limits. Oversized ordinary source strings are rejected before escaping, caching or generating a chat link. Valid GLT1 wire, supported conversions and complete transfers stay unchanged. Transfer scheduling, protocol, GS/GLS, inspect and SavedVariables schema are unchanged. Raid/native acceptance remains open.

## 0.18.4-RC6 - 2026-12-07 (local, unpublished)



Cold startup retains help chapter metadata; complete help bodies load on first read from an optional addon. All ten languages, saved choices, search and EC help remain supported. Message tables instantiate only on first access per locale. Keep all installer folders together.

## 0.18.4-RC3 — local locale display fix

## 0.18.4-RC5 — 2026-12-07

README and visual identity RC for original WoW 3.3.5a.

- Product-specific gold/blue logo and wordmark, with light/dark artwork and local PNG/SVG assets.
- Centered README header with live CI, prerelease version, client, language, issue and support badges.
- Short features and quick start, direct installer links, ten-language manual navigation and collapsible folder/developer details.
- Existing original screenshots, accepted emblems and upstream credits are retained. The complete logo assets accompany the installable documentation.

This is an RC prerelease. This revision changes documentation, artwork and release-version metadata; gameplay behavior, saved-data schemas and integration ownership are unchanged. Existing localization and searchable EC help are retained. No additional native-client acceptance or live installation is claimed.


## 0.18.4-RC4 — 2026-12-07

Documentation and localization RC for original WoW 3.3.5a.

- Ten selectable UI/help languages: enUS, deDE, frFR, esES, esMX, ruRU, koKR, zhCN, zhTW and huHU; enGB uses enUS. New installations follow the client language and manual choices persist.
- Complete Markdown manuals and chapter-based help inside the native ElvUI /ec tree, with a language selector and cross-chapter search.
- Language names follow the selected UI language and include stable locale codes. This avoids foreign-script-only labels in the selector.
- Addon identities remain unchanged in every language. Hungarian retains English WoW names and established game terminology.
- Buy Me a Coffee support link in the documentation and generated in-game guide: https://buymeacoffee.com/mortoize.
- Existing character/guild data, native client locale, user font settings and integration ownership are preserved. No new automatic financial action is introduced.

This remains an RC prerelease. Additional language catalogs contain machine translation and welcome native-speaker review. Asian-language content requires appropriate font coverage; readable language labels alone do not provide CJK/Hangul glyphs. Native renderer/combat/server acceptance is separate from offline CI. Close WoW, back up your own SavedVariables, install every addon folder from the ZIP, and restart the entire client. Do not copy someone else's WTF files.


Language names follow the selected UI language and include ASCII locale IDs. Addon names and colored version headers retain their original English identity in every locale. No font/profile, GetLocale, protocol or SavedVariables change.

## 0.18.4-RC2 — local documentation packaging

Bundle all public root Markdown referenced by the manual. Repository source/license links remain usable from the installer. Previous unpublished candidate archives are retained. Runtime behavior is unchanged.

# Changelog

## 0.18.4-RC1 — local, unpublished

- Added all original WotLK client locales plus Hungarian, automatic client matching and manual selection.
- Added complete multilingual Markdown guides and EC chapter/search readers.
- Kept native data, player text, original dependencies and English WoW terminology in Hungarian.
- Offline verification and local packages only; no GitHub publication or live deployment.

## 0.18.3-RC2 — 2026-12-06

Publication packaging release: documented source, explicit installer manifest, component notices, portable regression checks and automatic prereleases. Existing gameplay behavior and saved-data ownership are preserved.

# Changelog

## 0.18.2-RC2 — 2026-12-03

RC2 release coordination; runtime behavior remains the validated predecessor behavior. Package: `ElvUI_GearLens_v0.18.2_RC2.zip`. Validation and release proof: `_Knowledge/RC2Repairs_20261203/REPORT_HU.md` in the canonical collection. This RC2 package is not automatically deployed. Earlier dated reports below retain their original scope.

## 0.18.1-RC2 — 2026-12-02

Fix profession trinkets rejected by the native item reader when their template is Trade Goods / Other, including Indestructible Alchemist's Stone. Accessory equip locations do not require an armor subclass; armor, weapon and relic proficiency checks remain strict. Known raw gear can generate a plan and publish GLS with the original partial-effect marker. No numerical model, saved schema or GRM capture policy change.

The released RC1 reader reproduces the rejection. New Lua 5.1 coverage exercises plans and the shared score pipeline for all 33 profiles; a separate read-only investigation replays the local character metadata. See Development/GLS_INVESTIGATION_20261202_HU.md for Casylia/Sapica evidence, GRM guild/completeness limits and duplicate checks. No client or WTF writes.

## 0.18.1-RC1 — 2026-11-30

RC1 promotion after the user reported successful client testing of 0.18.0-beta5. New patch version and package; runtime behavior unchanged. Version identifiers and current release documentation updated. No live deployment; previous versioned archives preserved.

## 2026-11-30 — 0.18.0-beta4

Az üres talent-/sablonmunka frame elrejtve marad. Tényleges talenttanulás, sablonkérés és kimenő sabloncsomag felébreszti; befejezés vagy timeout után leáll. A rejtett frame továbbra is kap eseményeket. Üres queue-tábla nem indít ShareTick hívást. Pontozás, tervek, talenttanulási ellenőrzések és comm-protokoll változatlan.

## 2026-11-29 — 0.18.0-beta3

- Replace GearLens's top tab container with the external native ElvUI tree. Keep eight pages, ten class children and sixteen help chapters in one navigation tree, with a useful quick-access parent.
- Group settings in named gold native InlineGroups, following GuildDKP. Move existing class filters to their page, clarify the full character-settings reset and add its native confirmation. Keep original setting/action objects, callbacks and saved scope.
- Reproduce beta2's duplicate help reader with the original released Options.lua and native AceConfigDialog. Each current parent/chapter has one search/reader and no nested tree/tab panel. Retain blue input focus/carets; restore complete pooled border RGBA through isolated mouse-transparent markers.
- Verify original fork schema/dialog/Flow/widgets in HU/EN at three widths, plus existing GearLens and ecosystem regressions. Retain beta2's original-client Show/Hide fix. Offline results are in EC-TREE-RESULTS.json; live rendering remains pending.

## 2026-11-29 — 0.18.0-beta2

- Fix the original-client minimap-right-click crash at TalentPanel.lua:369. Replace all seven unsupported `SetShown` calls with a local native Show/Hide helper, covering library rows, talent nodes, comparison controls, glyph rows/buttons and import/export action visibility.
- Remove the false `SetShown` API from both GearLens fixtures. Reproduce the released beta1 error unchanged at line 369, then exercise current launcher/class/pet/comparison/import/export visibility without that method. Historical unrelated regression checks inspect creation directly or normalize only archived visibility code in an isolated VM; no current runtime or frame prototype shim is used.
- Preserve Sidekick, launcher, layout, scores, saved schemas and dependencies. The client error is live evidence supplied by the user; the fix is offline verified, with live confirmation still pending.

## 2026-11-29 — 0.18.0-beta1

- Attach the 17-slot enhancement plan to player/inspect sheets, following visible backdrops and target GUIDs. Detach through header/native ElvUI movers, preserve detached group/inspect views and defer combat requests without replaying stale inspect targets. Grow rows with profile fonts and scroll on short screens.
- Add the approved gold armor/blue lens launcher with native profile mover/nudge, Carbonite dock ownership, drag suppression and common gesture/tooltip definitions. Keep dependencies, saved schemas, scoring and locked-plan targets unchanged.
- Cover three runtime editors, eighteen EC search definitions and owned mover coordinate fields with persistent blue native focus borders/carets, resting-border restoration and isolated AceGUI pools. Skin multiline scrollbars, populate the Help parent, preserve selected library/roster rows and unify brand/profile colors. Update bilingual embedded help.
- Offline native-widget and original ElvUI checks: UI-SIDEKICK-HU.md and UI-SIDEKICK-RESULTS.json. No live installation or native rendering/taint verification is implied.

## 2026-11-27 — 0.17.1-beta1

- Name dual-spec tabs from each group’s learned native tree totals. Separate the actual active group (gold border) from the viewed group (blue indicator); preserve previews, unavailable/empty/locked cases and stable group identities.
- Replace the chapter dropdown with native ElvUI tree navigation. Keep language and search on every chapter, filter the tree and route empty searches to a recoverable no-results page.
- Apply the recorded d7b56d/76b8e7 brand consistently, retain semantic color roles on profile updates, center button labels vertically, anchor rank text inside icons and separate tree headers from nodes. Fit windows against UIParent while preserving manual moves.
- Replace unsupported arrow glyphs with ASCII direction/comparison notation. Record this user rule in both shared AGENTS.md files and STANDARDS.md and enforce it before release. Reproduce released 0.17.0 ordinal labels/dropdown/arrow source. Offline and live limits: SPEC-TABS-HU.md and ELVUI-DESIGN-RESULTS.json.

## 2026-11-27 — 0.17.0-beta1

- Embed the complete bilingual help reader in GearLens’s ElvUI options. Keep language, ordered chapters, full-text search and paragraphs together. Route /glhelp directly to that page, preserving an already open configuration and deferring combat-time opening. Leave other addons’ legacy shared help untouched.
- Update instructions for the 144 templates, native glyph types, pinned comparisons/plans, compact audit, caps and independent acquisition filters. Export the same manual text for offline use.
- Apply one native ElvUI design through UIStyle to GearLens windows, dialogs, inputs, buttons, score labels and custom tooltips. Use profile templates/media/fonts and update existing font sizes on profile refresh. Preserve semantic differences and branded titles.
- Record embedded help and uniform native ElvUI design as the user’s shared addon-development baseline. Validate the actual fork’s AceConfigRegistry and skin/font function bodies; keep live rendering verification separate.

## 2026-11-27 — 0.16.2-beta1

- Read Major/Minor types from native glyph sockets instead of assuming an alternating native order. Keep portable template/export order; map placement, removal and chat links back to the correct native slot, and revalidate confirmation type/group.
- Recognize original MP5 socket-bonus text. Reject incomplete socket layouts from the session cache, retry missing native enhancement data with a ten-read budget outside combat, and report the affected item instead of a generic permanent wait. Preserve pinned plan targets and InspectData ownership.
- Rename the talent frame to avoid the account SavedVariables global. Validate owned Escape registrations, remove the legacy owned alias, and preserve the original shared registry binding and foreign entries.
- Reproduce all three released failures and test the original CloseSpecialWindows function through the installed MerfinPlus wrapper. Correct mock GetName to remain stable when an addon assigns a name field. Offline evidence: RUNTIME-REPAIR-RESULTS.json; live rendering, physical glyph use and native taint verification remain pending.

## 2026-11-27 — 0.16.1-beta1

- Add independent character options to exclude new honor and Wintergrasp/arena currency enchants, both enabled by default. Audit existing enhancement items against pinned vendor and original cost records; filter acquisition rules before candidate dominance/search.
- Preserve already worn enchant stats, intrinsic legality and actual GS/GLS. Keep eligible alternative application routes, crafting/recipe distinction and reputation purchases. Honor exclusion cannot fall back to a blocked Wintergrasp inscription by default.
- Include source policy in persistent-plan constraints. Mark old targets stale and label blocked audit cells; New plan explicitly computes replacements. Detect when restoring a removed, previously worn enchant would now require a blocked acquisition.
- Verify released 0.16.0 behavior, every profile, full tank caps, inspect and fixed-plan progress. Preserve talent/glyph comparison, popup security, scoring and cap-model implementations. Details: HONOR-ADVICE-HU.md and HONOR-ADVICE-RESULTS.json.

## 2026-11-27 — 0.16.0-beta1

- Shift-click a template to pin a per-character comparison for the selected Spec 1/Spec 2 or pet family. Persist an independent snapshot; hover previews, library edits and native updates cannot replace it. Normal click retains template editing.
- Show learned ranks with red borders, signed point differences, current/target tree totals, reset and level-budget notices. Pending native preview points do not count as learned. Close comparison to edit talent points; native glyph application remains explicit.
- Compare Major and Minor glyph sets independent of slot order. Show replacement/missing targets and bag quantities; distinguish unspecified, unavailable and level-locked cases. Bag updates refresh the open tooltip without rebuilding all talent trees.
- Disable Pet without an available native pet tree; handle disappearance, family changes, saved targets and draft preservation. Restore the last selected character group on dismissal.
- Preserve score/cap/fixed gem plans, the original learning modes and the popup taint fix. New per-character SavedVariables: ElvUI_GearLensTalentCompare, schema 1. Offline checks and live limits: TALENT-COMPARE-RESULTS.json.

## 2026-11-26 — 0.15.2-beta1

- Remove the assignment back to Blizzard's `StaticPopupDialogs` global during talent initialization. Register only GearLens-owned keys through the existing registry; native refund, enchant, trade and socket confirmations retain their entries.
- Add a Lua 5.1 global-write regression against the released 0.15.1 panel. The old initialization writes the shared binding; the fixed initialization does not. Correct the base mock to provide the FrameXML-owned registry before addons load.
- Retain the talent/glyph confirmations and saved templates. Clear previously accumulated taint by starting a fresh UI session after updating. Offline regression results do not execute WoW's native taint engine; live enchant confirmation remains to be checked.

## 2026-11-26 — 0.15.1-beta1

- Fix the original client's four-value GetTalentPrereqs records. The released three-value reader could abort the entire observed character/pet view with Unknown native prerequisite. The regression reproduces this with the released runtime and the corrected native contract.
- Preserve observed ranks/glyphs when a learning dependency cannot be identified; block learning for that unresolved case. Keep the editor in the player's class or summoned pet family; remove the hidden class-cycling label. Direct editing works without a template.
- Recover 31 purpose-specific builds with glyph plans from 18 existing guide documents, including Laydenton Fury 10/25/support variants, MM Hunter, tank and Shadow alternatives. All 88 default character templates have six original-Wrath glyph choices; unknown historical research samples are opt-in.
- Map the original Enslave Demon glyph alias and replace incompatible Classic Ret glyph choices with the prior Warmane Ret guide set. Preserve user templates and fixed enhancement plans.
- Document MM guide table/image discrepancies explicitly. Verification uses the corrected native contract; live-client validation of the new ZIP remains pending.

## 2026-11-26 — 0.15.0-beta1

- Add the compact ElvUI talent/glyph editor and native opening routes, with dual spec, hunter pet trees and the original preview/instant-learning CVar.
- Validate tier points, prerequisites, ranks and actual point budgets. Apply complete compatible templates with native preview learning, restore the original preference and require observed completion.
- Add editable personal templates with mandatory descriptions, revisioned built-ins, GLT1 full exports/imports and requested GLTAL1 chat sharing. Glyph plans remain separate from physical glyph application.
- Include 57 character references, six pet references and 50 historical Warmane allocations. All 33 scoring profiles have references; none is labelled verified current Warmane BiS. Preserve scoring, inspect ownership and fixed enhancement plans.
- Offline verification and live-client limits are recorded in TALENT-RESULTS.json and TALENTS-HU.md. No live deployment.

## 2026-11-26 — 0.14.1-beta1

- Move both audit launchers from the character-model area to the outer top edge of the visible player/inspect backdrop, leaving the native close button accessible.
- Enable mouse input and left-button release explicitly, restore the full hit rectangle and raise the frame level above the host. Follow skin/backdrop changes and window movement; retain screen clamping and ElvUI button styling.
- Reproduce released 0.14.0 mouse interception and verify 115 coordinate-dispatched hit/click checks plus 40 integration groups offline. Saved enhancement targets and score/cap calculations are unchanged. Live-client verification pending.

## 2026-11-26 — 0.14.0-beta1

- Persist one enhancement target outfit per character and talent group. Gem/enchant changes advance progress without rerunning optimization; changed equipment/build conditions are explicitly outdated until New plan.
- Replace expanded multi-page advice with a 780 × 490, 17-row equipment table, compact cap/progress header, exact-name cell tooltips and group character selector.
- Put short audit buttons above both player and inspect summaries. Inspect entry selects the target; worn-item tooltips and the window share its locked plan.
- Add character-local ElvUI_GearLensPlans persistence, bounded history protecting owner/active targets, and regressions for step-by-step native gem/enchant completion, reload, scope, explicit replan, inspect progress and compact geometry. Existing score model and integration contract remain separate. Live-client rendering pending.

## 2026-11-26 — 0.13.1-beta1

- Fixed Alt class/spec overlap with automatic comparison tooltips, including delayed visibility/resize, different effective scales and screen clamping. Preserve native comparison anchors and avoid repeated moves or stat recalculation on stable hover.
- Removed the unrequested Unholy tank advice variant and setting. Keep the approved 33 profiles; old stored role values cannot change Unholy DPS.
- Validation: released 0.13.0 overlap reproduction using original 3.3.5 FrameXML, corrected layout regressions, existing native modifier/inspect/redraw tests and full ecosystem suite. Live-client rendering pending. See ALT-COMPARE-RESULTS.json.

## 2026-11-26 — 0.13.0-beta1

- Replaced independent enhancement priorities with one verified outfit plan: tank safety, active meta and selected stat floors precede filler.
- Added actual talent/race/weapon/glyph adjustments, level 1–80 rating conversion, hard/proc ArP strategies, optional rotation-specific haste, profession constraints and an Unholy tank advice role.
- Publish all slots atomically; retain stable inspect caches and invalidate changed inputs. Display remaining deficits, AUTO fallbacks and scenario assumptions.
- Validation: current CAP-ADVICE-RESULTS.json, targeted Lua 5.1 constraints/oracle, native inspect lifecycle and the full ecosystem suite. Live-client check pending. GLS model 4 and its shared score contract remain separate.

## 2026-11-24 — Development source migration

- Established the GitHub-ready source repository from the current `0.12.9-beta1` working tree.
- Added repository documentation, Git ignore/attribute rules and editor defaults.
- Preserved runtime source bytes, assets, original release notes and existing attribution.
- No addon release or runtime change was made by this migration.

Earlier release history remains in the original documentation under `Source/`.

## 2026-11-24 — Tests included

Moved existing development tests and helpers beside Source, retained compatibility paths, documented prerequisites and excluded large local-only research inputs from Git.

## 0.18.0-beta5 — 2026-11-30

Collection audit repairs and install-only runtime packaging. Data ownership and prior archives preserved; see the collection repair report for exact behavior and verification.


## 0.18.9-RC1 (development candidate)

Caches decoded reference ceilings by immutable content in bounded session memory. Identical scoring on Lua 5.1 and LuaJIT; no GS/GLS formula or settings migration. Native client acceptance pending.


## 0.18.9-RC2

Accepted first-pass Lua 5.1/LuaJIT behavior is unchanged. Refresh installer download links and accepted-state release metadata; previous immutable RC package is retained.
