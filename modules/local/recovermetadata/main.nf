// recover_metadata (bpcsr2fasta): for given peptides of a bpcsr2fasta run, every path they
// come from, with protein, positions, variants, modifications and mass, as CSV
// (https://github.com/Sengenhoff-tim/bpcsr2FASTA#recovering-how-peptides-were-built).
//
// The graphs are passed separately because graphs.idx records where the .bpcsr was during
// the run; after publishing it has moved. recover_metadata refuses a changed file. It
// writes no log file; its warnings and errors are on stderr (.command.err).
process RECOVERMETADATA {
    tag "$meta.id"
    label 'process_single'

    // The bpcsr2fasta image holds both binaries (setup.sh, bin/Docker/bpcsr2fasta.Dockerfile).
    container 'bpcsr2fasta:dev'

    input:
    tuple val(meta), path(run_dir, stageAs: 'run/*'), path(graphs), path(ids_file)
    // run_dir:  output directory of the bpcsr2fasta run (peptides.fasta, metadata.bin,
    //           accessions.csv, graphs.idx, run_params.txt; plain or gzipped)
    // graphs:   the run's .bpcsr
    // ids_file: peptide ids, one per line: the s of the FASTA header >pg|s:c

    output:
    tuple val(meta), path("${prefix}.recovered.csv"), emit: csv
    tuple val("${task.process}"), val('recover_metadata'), eval("recover_metadata --version | sed 's/^recover_metadata //'"), topic: versions, emit: versions_recover_metadata

    script:
    def args = task.ext.args ?: ''
    prefix   = task.ext.prefix ?: "${meta.id}"
    """
    recover_metadata \\
        --outdir ${run_dir} \\
        --graphs ${graphs} \\
        --ids_file ${ids_file} \\
        --output ${prefix}.recovered.csv \\
        ${args}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    echo "ID,ACC,SPOS,EPOS,MSSCLVG,VARS,PTMS,MASS,EMITTED,QUALIFIERS" > ${prefix}.recovered.csv
    """
}
