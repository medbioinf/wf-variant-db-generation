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
    // Input/output
    input: Path
    zip_output: Boolean = true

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

    //
    // WORKFLOW: Run main workflow
    //
    NFCORELIKE_VARIANT_DB_GENERATION (
        PIPELINE_INITIALISATION.out.samplesheet,
        params.outdir,
    )

    //
    // SUBWORKFLOW: Run completion tasks
    //
    PIPELINE_COMPLETION (
        params.monochrome_logs,
    )
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
