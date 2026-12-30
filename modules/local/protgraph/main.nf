// ProtGraph: protein graphs from a UniProt flat file, exported as binary CSR (.bpcsr) for
// bpcsr2fasta (https://github.com/mpc-bioinformatics/ProtGraph).
//
// -elbpcsr and -amw are fixed: bpcsr2fasta reads the .bpcsr, and without the monoisotopic
// weights every peptide weighs 0, so the database comes out empty (with only a warning).
// Settings that change the graphs are inputs; the export's tuning comes from
// task.ext.args (conf/modules.config). ProtGraph's peptide filters (--pep_*) only act on
// its own peptide exports, not on the .bpcsr, so they are not set.
process PROTGRAPH {
    tag "$meta.id"
    label 'process_high'

    conda "${moduleDir}/environment.yml"
    container 'quay.io/biocontainers/protgraph:0.3.13--pyhdfd78af_0'

    input:
    tuple val(meta), path(flat_file)  // UniProt flat file (SwissProt/EMBL text)
    val features                      // feature tables to build in, comma-separated, e.g. VARIANT,VAR_SEQ
    val digestion                     // gluc, trypsin, skip or full
    val fixed_mods                    // fixed modifications, `<aa>:<delta mass>` comma-separated, or '' for none
    val variable_mods                 // variable modifications, `<aa>:<delta mass>` comma-separated, or '' for none

    output:
    tuple val(meta), path("${prefix}/database.bpcsr")         , emit: bpcsr
    tuple val(meta), path("${prefix}.graph_statistics.csv")   , emit: statistics
    tuple val("${task.process}"), val('protgraph'), eval("python -c \"import importlib.metadata as m; print(m.version('protgraph'))\""), topic: versions, emit: versions_protgraph

    script:
    def args          = task.ext.args ?: ''
    prefix            = task.ext.prefix ?: "${meta.id}"
    def feature_args  = features.toString().tokenize(',').collect { feature -> "-ft ${feature.trim()}" }.join(' ')
    def fixed_args    = fixed_mods    ? fixed_mods.toString().tokenize(',').collect { mod -> "-fm ${mod.trim()}" }.join(' ')    : ''
    def variable_args = variable_mods ? variable_mods.toString().tokenize(',').collect { mod -> "-vm ${mod.trim()}" }.join(' ') : ''
    """
    protgraph \\
        --num_of_processes ${task.cpus} \\
        --output_csv ${prefix}.graph_statistics.csv \\
        -eo ${prefix} \\
        -elbpcsr \\
        -amw \\
        ${feature_args} \\
        --digestion ${digestion} \\
        ${fixed_args} \\
        ${variable_args} \\
        ${args} \\
        ${flat_file}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    mkdir ${prefix}
    touch ${prefix}/database.bpcsr
    touch ${prefix}.graph_statistics.csv
    """
}
