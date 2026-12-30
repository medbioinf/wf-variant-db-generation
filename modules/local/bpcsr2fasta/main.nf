// bpcsr2fasta: the peptides of ProtGraph graphs (.bpcsr) whose mass falls into one of the
// query ranges, deduplicated, as FASTA, with the metadata that traces each one back to its
// proteins and variants (https://github.com/Sengenhoff-tim/bpcsr2FASTA).
//
// Settings that change the result are inputs. Performance and logging flags come from
// task.ext.args (conf/modules.config). Threads and memory come from the task.
process BPCSR2FASTA {
    tag "$meta.id"
    label 'process_high'

    // Built locally by setup.sh (bin/Docker/bpcsr2fasta.Dockerfile); no conda package yet.
    container 'bpcsr2fasta:dev'

    input:
    tuple val(meta), path(graphs), path(queries)
    val max_variants          // variants per peptide, at most
    val max_ptms              // PTMs per peptide, at most
    val max_missed_cleavages  // missed cleavages per peptide, at most
    val lower_bound           // lowest peptide mass searched, in Da
    val upper_bound           // highest peptide mass searched, in Da
    val zip_output            // gzip peptides.fasta, metadata.bin and accessions.csv

    // One output per file and no output for the directory: Nextflow publishes files inside
    // an output directory only as part of it, and a published directory replaces what is
    // already at its target (the sample's directory, see conf/modules.config).
    output:
    tuple val(meta), path("${prefix}/peptides.fasta{,.gz}") , emit: fasta
    tuple val(meta), path("${prefix}/metadata.bin{,.gz}")   , emit: metadata
    tuple val(meta), path("${prefix}/accessions.csv{,.gz}") , emit: accessions
    tuple val(meta), path("${prefix}/graphs.idx")           , emit: graph_index
    tuple val(meta), path("${prefix}/run_params.txt")       , emit: run_params
    tuple val(meta), path("${prefix}.exceptions.log")       , emit: log
    tuple val("${task.process}"), val('bpcsr2fasta'), eval("bpcsr2fasta --version | sed 's/^bpcsr2fasta //'"), topic: versions, emit: versions_bpcsr2fasta

    script:
    def args   = task.ext.args ?: ''
    prefix     = task.ext.prefix ?: "${meta.id}"
    def no_zip = zip_output ? '' : '--no_zip'
    // --memory is in GiB, at least 1
    def memory = task.memory ? Math.max(1L, task.memory.toGiga() as long) : 1
    """
    bpcsr2fasta \\
        --graphs ${graphs} \\
        --queries ${queries} \\
        --outdir ${prefix} \\
        --max_variants ${max_variants} \\
        --max_ptms ${max_ptms} \\
        --max_missed_cleavages ${max_missed_cleavages} \\
        --lower_bound ${lower_bound} \\
        --upper_bound ${upper_bound} \\
        ${no_zip} \\
        --threads ${task.cpus} \\
        --memory ${memory} \\
        ${args}

    # The log is written to the working directory; the lock only matters while the run lasts.
    mv exceptions.log ${prefix}.exceptions.log
    rm -f ${prefix}/.lock
    """

    stub:
    prefix  = task.ext.prefix ?: "${meta.id}"
    def ext = zip_output ? '.gz' : ''
    """
    mkdir ${prefix}
    touch ${prefix}/peptides.fasta${ext} ${prefix}/metadata.bin${ext} ${prefix}/accessions.csv${ext}
    touch ${prefix}/graphs.idx ${prefix}/run_params.txt
    touch ${prefix}.exceptions.log
    """
}
