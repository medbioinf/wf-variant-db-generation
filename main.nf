#!/usr/bin/env nextflow
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    nf-core-like/variant-db-generation
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Github : https://github.com/nf-core-like/variant-db-generation
----------------------------------------------------------------------------------------
*/

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT FUNCTIONS / MODULES / SUBWORKFLOWS / WORKFLOWS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { VARIANT_DB_GENERATION  } from './workflows/variant-db-generation'
include { PIPELINE_INITIALISATION } from './subworkflows/local/utils_nfcore_variant-db-generation_pipeline'
include { PIPELINE_COMPLETION     } from './subworkflows/local/utils_nfcore_variant-db-generation_pipeline'
include { RECOVER_METADATA        } from './subworkflows/local/recover_metadata'
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    PARAMETERS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Typed, so command-line values are converted (`--zip_output false` is a Boolean) and
    an undeclared parameter is an error. Descriptions are in nextflow_schema.json.
    Parameters that configs read before this block is resolved stay in nextflow.config:
    outdir, publish_dir_mode, monochrome_logs, trace_report_suffix,
    pipelines_testdata_base_path, config_profile_*, custom_config_*.
----------------------------------------------------------------------------------------
*/

params {
    // Mode: build the search FASTA per sample (--input), or recover the metadata of
    // peptides of a built sample (--sample_dir, --ids_file)
    mode: String = 'build'

    // Input/output
    input: Path?                    // required in build mode
    zip_output: Boolean = true

    // Metadata recovery (mode recover)
    sample_dir: Path?               // <outdir>/samples/<sample> of a build run
    ids_file: Path?                 // peptide ids, one per line (the s of >pg|s:c)
    extra_recover_metadata_args: String?

    // What the search FASTA holds
    features: String = 'VARIANT,VAR_SEQ'
    digestion: String = 'trypsin'
    min_da: Integer = 100
    max_da: Integer = 10000
    max_variants: Integer = 3
    max_ptms: Integer = 3
    max_missed_cleavages: Integer = 3

    // Query builder
    query_builder_ppm: Integer = 10

    // variants2uniprot: references (plain paths, nothing is downloaded: docs/usage.md)
    uniprot_xml: Path?
    ensembl_fasta: Path?
    ensembl_idmapping: Path?
    ensure_accessions: Path?
    exclude_accessions: Path = "${projectDir}/assets/exclude_accessions.txt"
    include_uniprot_variants: Boolean = true
    uniprot_api_fallback: Boolean = false
    ensembl_api_fallback: Boolean = false

    // variants2uniprot REST API settings (unset: the tool's default)
    api_timeout_secs: Integer?
    api_max_attempts: Integer?
    api_retry_backoff_ms: Integer?
    extra_variants2uniprot_args: String?

    // ProtGraph
    protgraph_fixed_mod: String?
    protgraph_variable_mod: String?
    protgraph_elbpcsr_pdbs: Integer = 2
    extra_protgraph_args: String?

    // bpcsr2fasta performance and logging (unset: the tool's default)
    bpcsr2fasta_zip_level: Integer?
    bpcsr2fasta_passes: Integer?
    bpcsr2fasta_no_keep_graphs: Boolean = false
    bpcsr2fasta_max_file_handles: Integer?
    bpcsr2fasta_log_level: String?
    extra_bpcsr2fasta_args: String?

    // Boilerplate
    help: String?                   // a flag, or the name of a parameter to show
    help_full: Boolean = false
    show_hidden: Boolean = false
    version: Boolean = false
    validate_params: Boolean = true
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    NAMED WORKFLOWS FOR PIPELINE
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

//
// WORKFLOW: Run main analysis pipeline depending on type of input
//
workflow NFCORELIKE_VARIANT_DB_GENERATION {

    take:
    samplesheet // channel: samplesheet read in from --input
    outdir      // string: output directory

    main:

    //
    // WORKFLOW: Run pipeline
    //
    VARIANT_DB_GENERATION (
        samplesheet,
        outdir,
    )
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

workflow {

    main:
    checkModeParams()

    //
    // SUBWORKFLOW: Run initialisation tasks
    //
    PIPELINE_INITIALISATION (
        params.version,
        params.validate_params,
        params.monochrome_logs,
        args,
        params.outdir,
        params.input,
        params.help,
        params.help_full,
        params.show_hidden,
    )

    if (params.mode == 'recover') {
        //
        // SUBWORKFLOW: Recover the metadata of peptides of a built sample
        //
        def sample_dir = params.sample_dir
        def graphs     = sample_dir.resolve('database.bpcsr')
        if (!graphs.exists()) {
            error("--sample_dir ${sample_dir} has no database.bpcsr: pass a sample directory of a build run (<outdir>/samples/<sample>)")
        }
        RECOVER_METADATA (
            channel.of([ [ id: sample_dir.name ], sample_dir, graphs, params.ids_file ]),
        )
    } else {
        //
        // WORKFLOW: Run main workflow
        //
        NFCORELIKE_VARIANT_DB_GENERATION (
            PIPELINE_INITIALISATION.out.samplesheet,
            params.outdir,
        )
    }

    //
    // SUBWORKFLOW: Run completion tasks
    //
    PIPELINE_COMPLETION (
        params.monochrome_logs,
    )
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

// The params each mode needs (also in nextflow_schema.json; checked here too, so it holds
// with --validate_params false). --help and --version need none.
def checkModeParams() {
    if (params.help || params.help_full || params.version) {
        return
    }
    if (params.mode == 'recover') {
        if (!params.sample_dir || !params.ids_file) {
            error("--mode recover needs --sample_dir (<outdir>/samples/<sample> of a build run) and --ids_file")
        }
        if (params.input) {
            error("--input is for --mode build; --mode recover reads --sample_dir")
        }
    } else if (params.mode == 'build') {
        if (!params.input) {
            error("--input is required: a samplesheet (see docs/usage.md)")
        }
    } else {
        error("--mode must be build or recover, not '${params.mode}'")
    }
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
