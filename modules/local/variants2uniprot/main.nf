// variants2uniprot: a UniProt flat file as input for ProtGraph, with the sample's variants
// (ENST-based) written into the entries they map to
// (https://github.com/Sengenhoff-tim/variants2uniprot).
//
// Every file input is optional: pass [] to leave it out (the tool then warns and treats
// it as empty). Settings that change the result are inputs; the REST API settings come
// from task.ext.args (conf/modules.config).
process VARIANTS2UNIPROT {
    tag "$meta.id"
    label 'process_single'

    // Built locally by setup.sh (bin/Docker/variants2uniprot.Dockerfile); no conda package yet.
    container 'variants2uniprot:dev'

    input:
    tuple val(meta), path(sample_variants)  // ENST variants, one `<ENST> <pos><ref>><pos><alt>` per line
    path uniprot_xml                         // UniProt XML (.xml or .xml.gz)
    path ensembl_fasta                       // Ensembl protein FASTA (.fa or .fa.gz)
    path ensembl_idmapping                   // UniProt id mapping (.dat or .dat.gz)
    path ensure_accessions                   // accessions to ensure, one per line
    path exclude_accessions                  // canonical accessions to leave out, one per line
    val include_uniprot_variants             // keep UniProt's own variant annotations
    val uniprot_api_fallback                 // fetch accessions missing from the XML from UniProt
    val ensembl_api_fallback                 // fetch transcripts missing from the FASTA from Ensembl

    output:
    tuple val(meta), path("${prefix}.txt") , emit: flat_file
    tuple val(meta), path("${prefix}_logs"), emit: logs
    tuple val("${task.process}"), val('variants2uniprot'), eval("variants2uniprot --version | sed 's/^variants2uniprot //'"), topic: versions, emit: versions_variants2uniprot

    script:
    def args = task.ext.args ?: ''
    prefix   = task.ext.prefix ?: "${meta.id}"
    def sample_variants_arg    = sample_variants    ? "--sample-variants ${sample_variants}"       : ''
    def uniprot_xml_arg        = uniprot_xml        ? "--uniprot-xml ${uniprot_xml}"               : ''
    def ensembl_fasta_arg      = ensembl_fasta      ? "--ensembl-fasta ${ensembl_fasta}"           : ''
    def ensembl_idmapping_arg  = ensembl_idmapping  ? "--ensembl-idmapping ${ensembl_idmapping}"   : ''
    def ensure_accessions_arg  = ensure_accessions  ? "--ensure-accessions ${ensure_accessions}"   : ''
    def exclude_accessions_arg = exclude_accessions ? "--exclude-accessions ${exclude_accessions}" : ''
    """
    variants2uniprot \\
        --output ${prefix}.txt \\
        --log-dir ${prefix}_logs \\
        ${sample_variants_arg} \\
        ${uniprot_xml_arg} \\
        ${ensembl_fasta_arg} \\
        ${ensembl_idmapping_arg} \\
        ${ensure_accessions_arg} \\
        ${exclude_accessions_arg} \\
        --include-uniprot-variants=${include_uniprot_variants} \\
        --uniprot-api-fallback=${uniprot_api_fallback} \\
        --ensembl-api-fallback=${ensembl_api_fallback} \\
        ${args}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.txt
    mkdir ${prefix}_logs
    touch ${prefix}_logs/stub.log
    """
}
