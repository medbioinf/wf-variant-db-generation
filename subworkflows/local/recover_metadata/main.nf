//
// Metadata recovery for peptides of a bpcsr2fasta run: which proteins, positions, variants
// and modifications each comes from. Takes the run's files wherever they are (a sample
// directory of this pipeline, or a run elsewhere); no input conversion.
//

include { RECOVERMETADATA } from '../../../modules/local/recovermetadata'

workflow RECOVER_METADATA {

    take:
    ch_recover // channel: [ meta, run_dir, graphs, ids_file ]
               //   run_dir:  output directory of the bpcsr2fasta run
               //   graphs:   the run's .bpcsr
               //   ids_file: peptide ids, one per line (the s of >pg|s:c)

    main:
    RECOVERMETADATA(ch_recover)

    emit:
    csv = RECOVERMETADATA.out.csv // channel: [ meta, recovered.csv ]
}
