/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT MODULES / SUBWORKFLOWS / FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
include { paramsSummaryMap       } from 'plugin/nf-schema'
include { softwareVersionsToYAML } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { methodsDescriptionText } from '../subworkflows/local/utils_nfcore_variant-db-generation_pipeline'
include { ADDVARIANTS } from '../modules/local/addvariants/main.nf'
include { PROTGRAPH } from '../modules/local/protgraph/main.nf'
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
    ch_aa_changes // channel: samplesheet read in from --input
    ch_mzml
    database_params
    merger_fetch_params
    protgraph_params
    outdir              // path: output directory

    main:

    def ch_versions = channel.empty()

    BCFTOOLSPLUGINSPLITVEP(ch_aa_changes)

    ADDVARIANTS(BCFTOOLSPLUGINSPLITVEP.out.gz, database_params, merger_fetch_params)
    
    PROTGRAPH(ADDVARIANTS.out.txt, protgraph_params)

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
