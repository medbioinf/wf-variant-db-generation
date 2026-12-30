# nf-core-like/variant-db-generation: Usage

> _Documentation of pipeline parameters is generated automatically from the pipeline schema and can no longer be found in markdown files._

## Introduction

<!-- TODO nf-core: Add documentation about anything specific to running your pipeline. For general topics, please point to (and add to) the main nf-core website. -->

## Samplesheet input

You will need to create a samplesheet with information about the samples you would like to analyse before running the pipeline. Use this parameter to specify its location. It has to be a comma-separated file with 3 columns, and a header row as shown in the examples below.

```bash
--input '[path to samplesheet file]'
```

### Multiple runs of the same sample

The `sample` identifiers have to be the same when you have re-sequenced the same sample more than once e.g. to increase sequencing depth. The pipeline will concatenate the raw reads before performing any downstream analysis. Below is an example for the same sample sequenced across 3 lanes:

```csv title="samplesheet.csv"
sample,fastq_1,fastq_2
CONTROL_REP1,AEG588A1_S1_L002_R1_001.fastq.gz,AEG588A1_S1_L002_R2_001.fastq.gz
CONTROL_REP1,AEG588A1_S1_L003_R1_001.fastq.gz,AEG588A1_S1_L003_R2_001.fastq.gz
CONTROL_REP1,AEG588A1_S1_L004_R1_001.fastq.gz,AEG588A1_S1_L004_R2_001.fastq.gz
```

### Full samplesheet

The pipeline will auto-detect whether a sample is single- or paired-end using the information provided in the samplesheet. The samplesheet can have as many columns as you desire, however, there is a strict requirement for the first 3 columns to match those defined in the table below.

A final samplesheet file consisting of both single- and paired-end data may look something like the one below. This is for 6 samples, where `TREATMENT_REP3` has been sequenced twice.

```csv title="samplesheet.csv"
sample,fastq_1,fastq_2
CONTROL_REP1,AEG588A1_S1_L002_R1_001.fastq.gz,AEG588A1_S1_L002_R2_001.fastq.gz
CONTROL_REP2,AEG588A2_S2_L002_R1_001.fastq.gz,AEG588A2_S2_L002_R2_001.fastq.gz
CONTROL_REP3,AEG588A3_S3_L002_R1_001.fastq.gz,AEG588A3_S3_L002_R2_001.fastq.gz
TREATMENT_REP1,AEG588A4_S4_L003_R1_001.fastq.gz,
TREATMENT_REP2,AEG588A5_S5_L003_R1_001.fastq.gz,
TREATMENT_REP3,AEG588A6_S6_L003_R1_001.fastq.gz,
TREATMENT_REP3,AEG588A6_S6_L004_R1_001.fastq.gz,
```

| Column    | Description                                                                                                                                                                            |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `sample`  | Custom sample name. This entry will be identical for multiple sequencing libraries/runs from the same sample. Spaces in sample names are automatically converted to underscores (`_`). |
| `fastq_1` | Full path to FastQ file for Illumina short reads 1. File has to be gzipped and have the extension ".fastq.gz" or ".fq.gz".                                                             |
| `fastq_2` | Full path to FastQ file for Illumina short reads 2. File has to be gzipped and have the extension ".fastq.gz" or ".fq.gz".                                                             |

An [example samplesheet](../assets/samplesheet.csv) has been provided with the pipeline.

## Reference files

The protein database is built from UniProt and Ensembl files that you download yourself
and pass as plain paths. The pipeline downloads nothing: which release fits depends on
your variant annotation (see [Matching releases](#matching-releases)), and a wrong one
does not make the run fail. All are read as downloaded; `.gz` files are decompressed
transparently.

| Parameter            | Content                                                                 | Example source (human)                                                                                                                                   | File                                |
| -------------------- | ----------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------- |
| `--uniprot_xml`       | UniProt entries; every entry is written to the database                 | [UniProt reference proteome UP000005640](https://ftp.expasy.org/databases/uniprot/current_release/knowledgebase/reference_proteomes/Eukaryota/UP000005640/) | `UP000005640_9606.xml.gz`           |
| `--ensembl_idmapping` | Links the sample's transcripts (ENST) to UniProt accessions             | [UniProt id mapping by organism](https://ftp.uniprot.org/pub/databases/uniprot/current_release/knowledgebase/idmapping/by_organism/)                     | `HUMAN_9606_idmapping.dat.gz`       |
| `--ensembl_fasta`     | Sequences for transcripts that no UniProt entry covers                  | [Ensembl human peptides](https://ftp.ensembl.org/pub/current_fasta/homo_sapiens/pep/)                                                                    | `Homo_sapiens.GRCh38.pep.all.fa.gz` (not `abinitio`) |

```yaml title="params.yaml"
uniprot_xml: "/refs/UP000005640_9606.xml.gz"
ensembl_idmapping: "/refs/HUMAN_9606_idmapping.dat.gz"
ensembl_fasta: "/refs/Homo_sapiens.GRCh38.pep.all.fa.gz"
```

Every reference is optional; a missing one counts as empty and the run goes on with a
warning in the variants2uniprot log:

| Left out              | Effect                                                                                                                                  |
| --------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `--uniprot_xml`        | Only the accessions the sample's transcripts map to (and `--ensure_accessions`) are written, and only with `--uniprot_api_fallback`; otherwise they are logged |
| `--ensembl_idmapping`  | No accessions are derived from the sample's transcripts. XML entries still get their variants through their own Ensembl cross-references; what is lost are accessions the XML lacks (fetched with `--uniprot_api_fallback`) |
| `--ensembl_fasta`      | Transcripts without a UniProt entry get no entry of their own, unless `--ensembl_api_fallback` fetches their sequence                  |

The REST API fallbacks are off by default. They fetch only what the local files lack, so
with all three references set they are rarely needed; without the references, a run
needs them for any output. Their timeouts and retries are the hidden parameters
`--api_timeout_secs`, `--api_max_attempts` and `--api_retry_backoff_ms`.

### Matching releases

Every sample variant is checked against the sequence it is placed on; a variant whose
reference residues do not match is logged and dropped. With a release that does not fit
the annotation, variants are dropped without the run failing. So:

- take the Ensembl FASTA from the Ensembl release your variants were annotated with (the
  VEP cache version);
- take the UniProt XML and the id mapping from the same UniProt release;
- check the counts of dropped records: variants2uniprot prints them at the end of its
  run, and its log (`<sample>_logs/`, emitted by the `VARIANTS2UNIPROT` process) lists
  every dropped record.

### Accession lists

- `--exclude_accessions`: canonical accessions left out of the database, one per line.
  The default, [`assets/exclude_accessions.txt`](../assets/exclude_accessions.txt), holds
  8 very large proteins (titin, mucin-16, ...) that make ProtGraph run for a very long
  time. The list is provisional and chosen by hand, not by a rule (see
  [`assets/README.md`](../assets/README.md)). Pass an empty file to keep every protein.
  Isoform accessions (e.g. `P04637-2`) are ignored; the file can't hold comments.
- `--ensure_accessions`: accessions to write in addition to the XML entries, one per line,
  e.g. to fetch entries the XML lacks with `--uniprot_api_fallback`.

## Running the pipeline

The typical command for running the pipeline is as follows:

```bash
nextflow run nf-core-like/variant-db-generation --input ./samplesheet.csv --outdir ./results  -profile docker
```

This will launch the pipeline with the `docker` configuration profile. See below for more information about profiles.

Note that the pipeline will create the following files in your working directory:

```bash
work                # Directory containing the nextflow working files
<OUTDIR>            # Finished results in specified location (defined with --outdir)
.nextflow_log       # Log file from Nextflow
# Other nextflow hidden files, eg. history of pipeline runs and old logs.
```

If you wish to repeatedly use the same parameters for multiple runs, rather than specifying each flag in the command, you can specify these in a params file.

Pipeline settings can be provided in a `yaml` or `json` file via `-params-file <file>`.

> [!WARNING]
> Do not use `-c <file>` to specify parameters as this will result in errors. Custom config files specified with `-c` must only be used for [tuning process resource specifications](https://nf-co.re/docs/running/run-pipelines#configuring-pipelines), other infrastructural tweaks (such as output directories), or module arguments (args).

The above pipeline run specified with a params file in yaml format:

```bash
nextflow run nf-core-like/variant-db-generation -profile docker -params-file params.yaml
```

with:

```yaml title="params.yaml"
input: './samplesheet.csv'
outdir: './results/'
<...>
```

You can also generate such `YAML`/`JSON` files via [nf-core/launch](https://nf-co.re/launch).

### Recovering how peptides were built

A search hit gives a peptide id: the `s` of its FASTA header `>pg|s:c`. To see where the
peptide comes from (every path in the graphs, with protein, positions, missed cleavages,
variants, modifications and mass), run the pipeline in recover mode on the sample's
directory of a build run:

```bash
nextflow run nf-core-like/variant-db-generation -profile docker \
    --mode recover \
    --sample_dir results/samples/SAMPLE1 \
    --ids_file ids.txt \
    --outdir results
```

`ids.txt` holds one id per line. The result is `results/recovered/SAMPLE1.recovered.csv`
(see [docs/output.md](output.md#recovered-metadata)). The sample directory must be
complete and unchanged: bpcsr2fasta's `recover_metadata` reads its recovery files and
`database.bpcsr`, and refuses a `.bpcsr` that differs from the one the run read.

The `EMITTED` column says whether the run's own limits and mass ranges emit a path. For
other ones, pass bpcsr2fasta's options through `--extra_recover_metadata_args` (e.g.
`'--max_variants 1'`). Recovery runs from the files alone, so it also works on a sample
directory copied elsewhere.

### Updating the pipeline

When you run the above command, Nextflow automatically pulls the pipeline code from GitHub and stores it as a cached version. When running the pipeline after this, it will always use the cached version if available - even if the pipeline has been updated since. To make sure that you're running the latest version of the pipeline, make sure that you regularly update the cached version of the pipeline:

```bash
nextflow pull nf-core-like/variant-db-generation
```

### Reproducibility

It is a good idea to specify the pipeline version when running the pipeline on your data. This ensures that a specific version of the pipeline code and software are used when you run your pipeline. If you keep using the same tag, you'll be running the same version of the pipeline, even if there have been changes to the code since.

First, go to the [nf-core-like/variant-db-generation releases page](https://github.com/nf-core-like/variant-db-generation/releases) and find the latest pipeline version - numeric only (eg. `1.3.1`). Then specify this when running the pipeline with `-r` (one hyphen) - eg. `-r 1.3.1`. Of course, you can switch to another version by changing the number after the `-r` flag.

This version number will be logged in reports when you run the pipeline, so that you'll know what you used when you look back in the future.

To further assist in reproducibility, you can use share and reuse [parameter files](#running-the-pipeline) to repeat pipeline runs with the same settings without having to write out a command with every single parameter.

> [!TIP]
> If you wish to share such profile (such as upload as supplementary material for academic publications), make sure to NOT include cluster specific paths to files, nor institutional specific profiles.

## Core Nextflow arguments

> [!NOTE]
> These options are part of Nextflow and use a _single_ hyphen (pipeline parameters use a double-hyphen)

### `-profile`

Use this parameter to choose a configuration profile. Profiles can give configuration presets for different compute environments.

Several generic profiles are bundled with the pipeline which instruct the pipeline to use software packaged using different methods (Docker, Singularity, Podman, Shifter, Charliecloud, Apptainer, Conda) - see below.

> [!IMPORTANT]
> We highly recommend the use of Docker or Singularity containers for full pipeline reproducibility, however when this is not possible, Conda is also supported.

The pipeline also dynamically loads configurations from [https://github.com/nf-core/configs](https://github.com/nf-core/configs) when it runs, making multiple config profiles for various institutional clusters available at run time. For more information and to check if your system is supported, please see the [nf-core/configs documentation](https://github.com/nf-core/configs#documentation).

Note that multiple profiles can be loaded, for example: `-profile test,docker` - the order of arguments is important!
They are loaded in sequence, so later profiles can overwrite earlier profiles.

If `-profile` is not specified, the pipeline will run locally and expect all software to be installed and available on the `PATH`. This is _not_ recommended, since it can lead to different results on different machines dependent on the computer environment.

- `test`
  - A profile with a complete configuration for automated testing
  - Includes links to test data so needs no other parameters
- `docker`
  - A generic configuration profile to be used with [Docker](https://docker.com/)
- `singularity`
  - A generic configuration profile to be used with [Singularity](https://sylabs.io/docs/)
- `podman`
  - A generic configuration profile to be used with [Podman](https://podman.io/)
- `shifter`
  - A generic configuration profile to be used with [Shifter](https://nersc.gitlab.io/development/shifter/how-to-use/)
- `charliecloud`
  - A generic configuration profile to be used with [Charliecloud](https://charliecloud.io/)
- `apptainer`
  - A generic configuration profile to be used with [Apptainer](https://apptainer.org/)
- `wave`
  - A generic configuration profile to enable [Wave](https://seqera.io/wave/) containers. Use together with one of the above (requires Nextflow `24.03.0-edge` or later).
- `conda`
  - A generic configuration profile to be used with [Conda](https://conda.io/docs/). Please only use Conda as a last resort i.e. when it's not possible to run the pipeline with Docker, Singularity, Podman, Shifter, Charliecloud, or Apptainer.

### `-resume`

Specify this when restarting a pipeline. Nextflow will use cached results from any pipeline steps where the inputs are the same, continuing from where it got to previously. For input to be considered the same, not only the names must be identical but the files' contents as well. For more info about this parameter, see [this blog post](https://www.nextflow.io/blog/2019/demystifying-nextflow-resume.html).

You can also supply a run name to resume a specific run: `-resume [run-name]`. Use the `nextflow log` command to show previous run names.

### `-c`

Specify the path to a specific config file (this is a core Nextflow command). See the [nf-core website documentation](https://nf-co.re/usage/configuration) for more information.

## Custom configuration

### Resource requests

Whilst the default requirements set within the pipeline will hopefully work for most people and with most input data, you may find that you want to customise the compute resources that the pipeline requests. Each step in the pipeline has a default set of requirements for number of CPUs, memory and time. For most of the pipeline steps, if the job exits with any of the error codes specified [here](https://github.com/nf-core/rnaseq/blob/4c27ef5610c87db00c3c5a3eed10b1d161abf575/conf/base.config#L18) it will automatically be resubmitted with higher resources request (2 x original, then 3 x original). If it still fails after the third attempt then the pipeline execution is stopped.

To change the resource requests, please see the [max resources](https://nf-co.re/docs/running/configuration/nextflow-for-your-system#set-max-resources) and [customise process resources](https://nf-co.re/docs/running/configuration/nextflow-for-your-system#customize-process-resources) section of the nf-core website.

### Custom Containers

In some cases, you may wish to change the container or conda environment used by a pipeline steps for a particular tool. By default, nf-core pipelines use containers and software from the [biocontainers](https://biocontainers.pro/) or [bioconda](https://bioconda.github.io/) projects. However, in some cases the pipeline specified version maybe out of date.

To use a different container from the default container or conda environment specified in a pipeline, please see the [updating tool versions](https://nf-co.re/docs/running/configuration/nextflow-for-your-system#update-tool-versions) section of the nf-core website.

### Custom Tool Arguments

A pipeline might not always support every possible argument or option of a particular tool used in pipeline. Fortunately, nf-core pipelines provide some freedom to users to insert additional parameters that the pipeline does not include by default.

To learn how to provide additional arguments to a particular tool of the pipeline, please see the [customising tool arguments](https://nf-co.re/docs/running/configuration/nextflow-for-your-system#modifying-tool-arguments) section of the nf-core website.

For the three main tools there is also a parameter that appends arguments directly:
`--extra_variants2uniprot_args`, `--extra_protgraph_args` and `--extra_bpcsr2fasta_args`
(e.g. `--extra_bpcsr2fasta_args '--bucket_size 32'` for one of bpcsr2fasta's hidden
knobs). They come after everything the pipeline sets. A flag the pipeline already sets
behaves differently per tool:

- variants2uniprot and bpcsr2fasta stop with an error.
- ProtGraph gives no error. A flag with one value takes the last one, so yours wins
  (e.g. a second `-elbpcsr_pdbs` or `--num_of_processes`). A flag that collects values
  adds yours to the pipeline's: `-ft`, `--digestion`, `-fm` and `-vm`, so another `-ft`
  adds a feature to those of `--features`. ProtGraph's peptide filters (`--pep_*`) have
  no effect on the `.bpcsr`; use `--min_da`, `--max_da` and `--max_missed_cleavages`
  instead.

### nf-core/configs

In most cases, you will only need to create a custom config as a one-off but if you and others within your organisation are likely to be running nf-core pipelines regularly and need to use the same settings regularly it may be a good idea to request that your custom config file is uploaded to the `nf-core/configs` git repository. Before you do this please can you test that the config file works with your pipeline of choice using the `-c` parameter. You can then create a pull request to the `nf-core/configs` repository with the addition of your config file, associated documentation file (see examples in [`nf-core/configs/docs`](https://github.com/nf-core/configs/tree/master/docs)), and amending [`nfcore_custom.config`](https://github.com/nf-core/configs/blob/master/nfcore_custom.config) to include your custom profile.

See the main [Nextflow documentation](https://www.nextflow.io/docs/latest/config.html) for more information about creating your own configuration files.

If you have any questions or issues please send us a message on [Slack](https://nf-co.re/join/slack) on the [`#configs` channel](https://nfcore.slack.com/channels/configs).

## Running in the background

Nextflow handles job submissions and supervises the running jobs. The Nextflow process must run until the pipeline is finished.

The Nextflow `-bg` flag launches Nextflow in the background, detached from your terminal so that the workflow does not stop if you log out of your session. The logs are saved to a file.

Alternatively, you can use `screen` / `tmux` or similar tool to create a detached session which you can log back into at a later time.
Some HPC setups also allow you to run nextflow within a cluster job submitted your job scheduler (from where it submits more jobs).

## Nextflow memory requirements

In some cases, the Nextflow Java virtual machines can start to request a large amount of memory.
We recommend adding the following line to your environment to limit this (typically in `~/.bashrc` or `~./bash_profile`):

```bash
NXF_OPTS='-Xms1g -Xmx4g'
```
