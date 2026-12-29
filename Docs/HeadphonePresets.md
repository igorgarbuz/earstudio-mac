# Headphone preset catalog

Both apps ship the same offline catalog. Equalizer → Presets → Headphone presets opens model search. Search ignores case, spacing and punctuation, and puts exact model names and numbers first. Choose the correct variant, including pad, revision or ANC mode. Source names include the measurement rig or category where available.

For models with a single measurement, the source is read-only. For models with several measurements, the list marks AutoEq’s recommendation when available and the preset opens with that source selected by default.

Choose **Source** to preview another measurement when available. On Mac, press Command-F in the catalog to focus search. The preview shows the preamp and intended band width below the curve. Choose **Apply** in the top right to send the displayed correction to the device. The screen stays open for comparison. If the settings already match, **Apply** turns on a bypassed equalizer and is disabled when EQ is already on. Going back without applying leaves the device unchanged. On Mac, use Command-[ to return to the catalog or Escape to close the sheet.

**Recently used** keeps up to five confirmed selections on this iPhone or Mac and reopens the exact measurement. To keep personal adjustments, edit the bands and save the current settings as a personal preset.

Applying writes the preamp and ten band gains together, followed by narrow Q on firmware 1.4.3 or later. The session verifies each write using EQ readback. On earlier firmware only the gains and preamp can be confirmed. Headphone corrections preserve headroom and analog compensation.

Applying a headphone, sound or saved preset turns on EQ after the device confirms the preset settings. Previewing, saving or importing presets leaves EQ unchanged. You can bypass EQ again at any time. If the connection drops during application, reconnect, inspect the current settings and apply again if needed.

**Sound presets** groups the 22 built-in curves such as Rock, Pop and Vocal Booster. Applying one replaces the current headphone correction. Up to five personal presets appear directly under **Your presets**. Larger libraries open in their own list or menu.

## Source and compatibility

The catalog derives from [AutoEq results](https://github.com/jaakkopasanen/AutoEq/tree/master/results). The generated JSON records the exact upstream Git revision. Each profile credits the source relative to the upstream results directory. A profile for model `name` and measurement `source` comes from `results/<source>/<name>/<name> FixedBandEQ.txt`. The catalog contains numerical preset settings. Raw headphone measurements and plots stay upstream.

The generated preset data is excluded from ES100 Control's GPL grant. The app preserves [AutoEq's MIT notice](../Packages/EarStudioKit/Sources/EarStudioCore/Resources/AutoEq-LICENSE.txt) for its software. The [AutoEq FAQ](https://github.com/jaakkopasanen/AutoEq/wiki/) explains why AutoEq cannot grant permission to redistribute the precomputed results.

The importer checks AutoEq’s fixed-band export, which prints centers of 31, 62, 125, 250, 500, 1000, 2000, 4000, 8000 and 16000 Hz and Q of 1.41. These map to ES100’s nominal bands and narrow Q. The importer skips profiles with a preamp or gain outside ±12 dB and reports each exclusion. A new upstream filter format or missing file stops generation for review. The plotted response estimates the ES100 response.

## Refreshing the catalog for future releases

Check upstream before each iPhone or Mac release. Both apps consume one checked-in snapshot, so a change reaches each platform with its next app update. Normal builds and CI read the bundled data offline.

From the ES100 Control repository root, use a fresh temporary checkout. The following commands need Git, Python 3 and network access to GitHub. They fetch only the index, preset texts and license needed from AutoEq.

```sh
catalog_checkout=$(mktemp -d)
git clone --filter=blob:none --no-checkout --depth=1 \
  https://github.com/jaakkopasanen/AutoEq.git "$catalog_checkout"
catalog_revision=$(git -C "$catalog_checkout" rev-parse HEAD)
git -C "$catalog_checkout" sparse-checkout set --no-cone \
  'results/**/* FixedBandEQ.txt' '/results/README.md' '/results/INDEX.md' '/LICENSE'
git -C "$catalog_checkout" checkout --detach "$catalog_revision"
python3 Tools/update-headphone-catalog.py "$catalog_checkout" "$catalog_revision"
```

1. Compare the SHA in the first line of the generated JSON with the previous revision. To reproduce a historical catalog, fetch its recorded SHA with `git -C "$catalog_checkout" fetch --depth=1 origin <full-sha>`, set `catalog_revision` to that SHA and repeat the detached checkout and generator commands.
2. Review upstream changes between the two revisions, including the license and any changed measurement-source notices. Inspect the generated diff, model/profile totals, removed models, recommended sources and skipped profiles. Investigate unexpected drops. If upstream changes the export format, verify it against ES100 hardware constraints before adapting the importer. Never clip a published correction to force a match.
3. Rerun the same generator with the same revision. The catalog and license must be byte-identical. Run `swift test --package-path Packages/EarStudioKit`, `./Tools/build.sh test` and `./Tools/build-ios.sh test`. In demo mode, search a model with multiple sources, switch the measurement and apply it. Before distribution, check gains and Q on a connected ES100 and record the firmware and observed result.
4. Commit the generated `HeadphoneCatalog.json` and `AutoEq-LICENSE.txt` under `Packages/EarStudioKit/Sources/EarStudioCore/Resources/` together with any importer changes. Include the revision, coverage changes and exclusions in the release PR. Update any notes that quote catalog counts. If the revision is unchanged, retain the checked-in snapshot.
