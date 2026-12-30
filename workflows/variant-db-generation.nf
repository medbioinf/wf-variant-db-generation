/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT MODULES / SUBWORKFLOWS / FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
include { paramsSummaryMap       } from 'plugin/nf-schema'
include { softwareVersionsToYAML } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { methodsDescriptionText } from '../subworkflows/local/utils_nfcore_variant-db-generation_pipeline'
include { VARIANTS2UNIPROT } from '../modules/local/variants2uniprot'
include { PROTGRAPH } from '../modules/local/protgraph'
include { BPCSR2FASTA } from '../modules/local/bpcsr2fasta'
include { BCFTOOLSPLUGINSPLITVEP } from '../modules/local/bcftoolspluginsplitvep'
include { QUERYBUILDER } from '../modules/local/querybuilder/main.nf'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

workflow VARIANT_DB_GENERATION {

    take:
    ch_samplesheet // channel: [ meta, vcf, mzml ] from --input
    outdir         // string: output directory

    main:

    def ch_versions = channel.empty()

    def ch_vcf  = ch_samplesheet.map { meta, vcf, _mzml -> [ meta, vcf ] }
    def ch_mzml = ch_samplesheet.map { meta, _vcf, mzml -> [ meta, mzml, params.query_builder_ppm ] }

    BCFTOOLSPLUGINSPLITVEP(ch_vcf)

    // An unset reference is passed as [] (left out); see docs/usage.md. The paths were
    // checked when the pipeline started (typed params).
    VARIANTS2UNIPROT(
        BCFTOOLSPLUGINSPLITVEP.out.gz,
        params.uniprot_xml ?: [],
        params.ensembl_fasta ?: [],
        params.ensembl_idmapping ?: [],
        params.ensure_accessions ?: [],
        params.exclude_accessions ?: [],
        params.include_uniprot_variants,
        params.uniprot_api_fallback,
        params.ensembl_api_fallback,
    )
    
    PROTGRAPH(
        VARIANTS2UNIPROT.out.flat_file,
        params.features,
        params.digestion,
        params.protgraph_fixed_mod ?: '',    // a process value input can't be null
        params.protgraph_variable_mod ?: '',
    )

    QUERYBUILDER(ch_mzml)

    BPCSR2FASTA(
        PROTGRAPH.out.bpcsr.join(QUERYBUILDER.out.csv, failOnMismatch: true, failOnDuplicate: true),
        params.max_variants,
        params.max_ptms,
        params.max_missed_cleavages,
        params.min_da,
        params.max_da,
        params.zip_output,
    )

    
    //
    // Collate and save software versions
    //
    def topic_versions = channel.topic("versions")
        .distinct()
        .branch { entry ->
            versions_file: entry instanceof Path
            versions_tuple: true
        }

    def topic_versions_string = topic_versions.versions_tuple
        .map { process, tool, version ->
            [ process[process.lastIndexOf(':')+1..-1], "  ${tool}: ${version}" ]
        }
        .groupTuple(by:0)
        .map { process, tool_versions ->
            tool_versions.unique().sort()
            "${process}:\n${tool_versions.join('\n')}"
        }

    def ch_collated_versions = softwareVersionsToYAML(ch_versions.mix(topic_versions.versions_file))
        .mix(topic_versions_string)
        .collectFile(
            storeDir: "${outdir}/pipeline_info",
            name:  'variant-db-generation_software_'  + 'versions.yml',
            sort: true,
            newLine: true
        )
    emit:
    versions       = ch_versions                 // channel: [ path(versions.yml) ]
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
