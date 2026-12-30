# TODO: update to the renamed tools (30 Dec)

Adapt the pipeline to `bpcsr2fasta` (was `protgraph_bpcsr_reader` / `bpcsr_to_fasta`,
https://github.com/Sengenhoff-tim/bpcsr2FASTA) and `variants2uniprot` (was
`ENST2UniProt-mapper` / `sp_embl_builder`, https://github.com/Sengenhoff-tim/variants2uniprot),
passing all their flags, as close to nf-core as the decisions below allow.

The uncommitted work from before is in `git stash` ("WIP before the tool update (30 Dec)");
what was worth keeping is redone in the steps below.

## Decisions

- **Settings:** flags that change the results are `val()` inputs of the modules;
  performance and system flags go to `ext.args`, built in `conf/modules.config` from
  params. Every flag of a tool is listed there, also when its param is null (null leaves
  the tool's own default). Full `ext.args` for everything (nf-core) is deferred.
- **Extra args:** `extra_variants2uniprot_args`, `extra_protgraph_args` (replaces
  `protgraph_additional_params`) and `extra_bpcsr2fasta_args`, appended last to the tool's
  `ext.args`; they also reach hidden knobs (`--bucket_size`, `--batch_kib`). A repeated
  flag is an error in the two Rust tools (clap), but protgraph (argparse) silently takes
  the last one: say so in `docs/usage.md`.
- **Params named like the tool flags** (`api_timeout_secs`, not `merger_timeout_secs`;
  `ensure_accessions`, not `uniprot_accessions`). `ebi_variants` and `ebi_source_type` go:
  variants2uniprot dropped EBI.
- **Defaults:** `protgraph_elbpcsr_pdb` 2 (the 29 Dec recheck: 5 pdbs gave +66% file size
  and ~30% wall, no gain), `min_da` 100 (below it only the empty peptide differs), gzipped
  output.
- **Exclude list:** the 8 accessions left out of the production runs (titin, mucin-16, …;
  `/home/ubuntu/thp1_test_run/exclude_accessions.txt`) become the default
  `exclude_accessions`. Provisional, chosen by hand, not by a rule: documented in
  `assets/README.md`, `docs/usage.md` and the schema. The old 162-accession
  `missing_ids.txt` (before the problem cases were narrowed down; its titin line was
  broken, `Q8WZ42A4D161`) is dropped.
- **Images:** local Dockerfiles, cloning `main`; no build-arg ref (the version comes from
  `--version`, `0.1.0-dev`). One image for `bpcsr2fasta` and `recover_metadata`.
  Bioconda deferred. No Singularity URLs: not needed outside nf-core proper, and
  Nextflow converts plain Docker names for Singularity itself.
- **protgraph 0.3.13** (newest on biocontainers and PyPI); the check below passed.
- **References:** plain path params, no download module: a wrong release would introduce
  errors the user doesn't see. `docs/usage.md` gets an explicit section, like
  variants2uniprot's "Data sources example (human)".
- **Outputs:** one directory per sample, `${outdir}/samples/<sample>/` (not "database": in
  proteomics that is the search FASTA alone, and the directory holds more).
- **Recovery:** input agnostic, no converters. Expected uses: in mspepid after FDR (A) and
  a recover mode here (B).
- **Resources:** nf-core template defaults in `conf/base.config` again (the 2 GB
  everywhere was local).

## Steps (one commit each)

0. [x] Stash the old work. [x] The 8-accession exclude list as
   `assets/exclude_accessions.txt` with `assets/README.md`; [ ] default of `exclude_accessions` (with step 3/6).
1. [x] Images (cloning `main`: builds only once `dev` is merged into `main` in both tool repos): `bin/Docker/bpcsr2fasta.Dockerfile`, `bin/Docker/variants2uniprot.Dockerfile`
   (clone `main`, binaries under their real names), tags `bpcsr2fasta:dev` and
   `variants2uniprot:dev`, `setup.sh`.
2. [x] `BPCSR2FASTA` (was CREATEPRECURSERFASTA): `val()` for max_variants, max_ptms,
   max_missed_cleavages, bounds, zip_output (`--no_zip` when false: today's `--zip` makes
   every run fail); `--threads`/`--memory` from `task`; zip level, passes, no_keep_graphs,
   max_file_handles, log level via `ext.args`; one emit per output file and the log;
   version from `--version`; stub; `meta.yml`. Graphs and queries joined per sample
   (`join`, fails on mismatch). Its params (`max_ptms`, `max_missed_cleavages`, `min_da`
   100, `bpcsr2fasta_*`, `extra_bpcsr2fasta_args`) and schema group already done here;
   the old `bpcsr_reader_*` params are gone. Checked with the local binary (zip, no zip,
   stub) on `bench_pdbs/inputs/dense_pdb1`. nf-test for the module comes with step 10.
3. [x] `VARIANTS2UNIPROT` (was ADDVARIANTS): path inputs sample variants, uniprot_xml,
   ensembl_fasta, ensembl_idmapping, ensure_accessions, exclude_accessions (`[]` if
   absent); `val()` for include_uniprot_variants, uniprot_api_fallback,
   ensembl_api_fallback; `--api-*` and `--log-dir` via `ext.args`; no hardcoded paths;
   drop `assets/TRS_idmap.txt.gz`; log dir as emit; version from `--version`.
   Done that way, except: `--log-dir` is set by the module (`<prefix>_logs`), not
   `ext.args`, so it can be emitted. Defaults follow the tool: both API fallbacks off
   (the old `ensembl_fallback` was on), `exclude_accessions` the 8-accession list
   (`.nf-core.yml` lets lint skip its `${projectDir}` default). Checked with the local
   binary (real run + stub) on the tool's 39-entry test XML.
4. [x] References in `docs/usage.md` (no download): sources, effect of each missing file, matching releases, accession lists.
5. [x] `PROTGRAPH`: one image for all engines (0.3.13), `--num_of_processes ${task.cpus}`,
   pdb default 2, `extra_protgraph_args`. Also: `-elbpcsr -amw` fixed in the script
   (checked: without `-amw` the weights are 0 and bpcsr2fasta finds nothing, 0 instead of
   7074 peptides, with only a warning), so `protgraph_mass_annotation` is gone; the
   `--pep_*` filters are gone (peptide-export options, no effect on the .bpcsr); mods as
   `<aa>:<mass>` lists (`protgraph_fixed_mod`, `protgraph_variable_mod`); statistics CSV
   emitted; `protgraph_params` tuple gone, the workflow reads params. Checked in Docker on
   the 39-entry flat file: the same 7074 peptides as a manual run; mods; stub.
6. [x] Params, schema, init subworkflow. Typed `params {}` block in `main.nf` (37 params;
   `nextflow.config` keeps only what configs read first: outdir, publish_dir_mode,
   monochrome_logs, trace_report_suffix, pipelines_testdata_base_path, config_profile_*,
   custom_config_*). The init subworkflow is the template's again (emits the samplesheet);
   the workflow splits it into VCF and mzML (fixes the swapped names). Samplesheet schema:
   the broken `anyOf` on a `ranges` column is gone, mzML required, unique samples.
   `validate_params` on by default. nf-core subworkflows updated (the old
   `utils_nextflow_pipeline` overflowed on `Path` params), so nf-schema 3.0.0.
   `.nf-core.yml`: `nextflow_config` and `schema_params` lint off until nf-core/tools
   supports typed params (4.2.2 doesn't). Checked: schema and `main.nf` agree (types,
   defaults); stub run of the whole pipeline, 2 samples, 10/10; a mistyped param, a bad
   modification and a duplicate sample fail at start. Nextflow 26.10.9 quirk: `-stub`
   puts `true` into `args`, so stub runs warn about a positional argument.
7. [x] Outputs to `${outdir}/samples/<sample>/`: the five bpcsr2fasta files, `database.bpcsr`,
   `ranges.csv`, `logs/` (bpcsr2fasta log, variants2uniprot log directory, protgraph
   statistics). Nothing else published (default `publishDir` off). `publish_dir_mode`
   stays the user's choice (`copy`); `docs/output.md` explains `link`/`symlink`. The
   BPCSR2FASTA `database` (directory) emit is gone: Nextflow publishes files inside an
   output directory only as part of it, and publishing a directory replaced
   `samples/<sample>/` and deleted the other files (checked). Recovery (8) reads the
   published directory. Checked with stub runs (fresh, resumed, `--zip_output false`).
8. [x] Recovery: `RECOVERMETADATA` module, `RECOVER_METADATA` subworkflow
   (`[meta, run_dir, graphs, ids_file]`: the graphs separately, because graphs.idx keeps
   the run's work path), `--mode recover --sample_dir <outdir>/samples/<sample> --ids_file
   <file>`, published to `<outdir>/recovered/<sample>.recovered.csv`. Mode params checked
   in the schema (top-level if/then/else; nf-core lint crashes on non-`$ref` entries in
   `allOf`) and in `main.nf` (also with `--validate_params false`). `extra_recover_metadata_args`.
   recover_metadata writes no log file (stderr). Checked: a real recovery gives the same
   CSV as a direct run; stub; 6 wrong-parameter cases fail at start with a message; the
   build stub still passes. Not done: the versions YAML in recover mode (collected only
   in the build workflow).
9. [x] `conf/base.config` back to the nf-core template (labels, `maxRetries 1`).
11. [ ] Ranges instead of mzML (added 30 Dec; before 10): samplesheet column `ranges`, a
    ready query file (`lower,upper` header, one mass range per line, as bpcsr2fasta reads
    it), as an alternative to `mzml`: exactly one of the two per row (schema `oneOf`, with
    an error message naming both). The workflow branches: mzML rows go through
    QUERYBUILDER, ranges rows straight to the join with the graphs. Not checked by the
    pipeline beyond the schema; bpcsr2fasta rejects a malformed file with the line.
12. [ ] Variants optional (added 30 Dec; before 10): `aa_changes` may be empty in the
    samplesheet. Such rows skip BCFTOOLSPLUGINSPLITVEP and pass `[]` as sample variants,
    so the FASTA holds UniProt's known variants only (`include_uniprot_variants`;
    with that off as well, the reference proteins only). To decide when doing it: rows
    without variants all build the same flat file and graphs, so build them once and
    share them (keyed by the references, not the sample) instead of once per sample.
13. [ ] Recovery `--verbose` (added 30 Dec; after bpcsr2fasta's todo section 6): once
    `recover_metadata` has it, a Boolean `recover_verbose` passed to the module (default
    false: peptide id to accession only; true: the full rows with positions, missed
    cleavages, variants, modifications, mass, EMITTED, qualifiers); schema,
    `docs/usage.md`, `docs/output.md`.
10. [ ] Small test dataset (a few variants, XML/FASTA/id mapping cut to a few proteins, a
    tiny mzML, a ranges file, a row without variants), `test` profile, nf-test (stubs + one real run), `nf-core pipelines lint`,
    README, `docs/usage.md`, `docs/output.md`, CHANGELOG.

## Boolean params from the command line (Nextflow ≥ 26.04): solved

Nextflow 26.10.9 keeps an untyped CLI param as a String (`--zip_output false` gave
`"false"`, which Groovy treats as true). Solved in step 6 by the typed params block.

## protgraph 0.3.13 check (30 Dec, `/home/ubuntu/bench_scratch/pg0313/`)

First 2000 entries of the production flat file, production flags (`-elbpcsr_pdb 2`):
0.3.12 60.3 s, 0.3.13 58.0 s; `.bpcsr` the same size (168,269,217 bytes) but not
byte-identical (graph order: protgraph builds in parallel). bpcsr2fasta reads both: the
same counts (18,046,082 peptides, 18,151,489 accession ids), digest fingerprints differ
(they may depend on accession numbering, which follows graph order). Pending: an
**Order-free comparison passes:** per peptide, sequence + sorted accession names,
hashed and sorted: identical for both (18,046,082 peptides, `dae30cd3…`), the same
accession names; only their numbering differs (it follows graph order). Full production
build with 0.3.13 (`full.sh`, `full.log`): 1620 s, 3,189,503,060 bytes (the same size as
the 0.3.12 production file); bpcsr2fasta on it: 922,041,765 peptides and 1,157,647,294
accession ids, as with 0.3.12, no duplicate sequences. **0.3.13 passes.**
