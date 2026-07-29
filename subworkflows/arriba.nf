include { ARRIBA; ARRIBA_FASTA; FASTA_FUSION_MERGE } from '../modules/arriba.nf'

workflow arriba_workflow {

    take:
        ch_bam
    main:

        ARRIBA(ch_bam, params.arriba_blacklist, params.fasta_genome, params.gtf)
        ARRIBA_FASTA(ARRIBA.out.fusions_high)
        FASTA_FUSION_MERGE(ARRIBA_FASTA.out.collect())
    
    emit:
        fusion_fasta = FASTA_FUSION_MERGE.out.ch_fusions_merged
        fusion_id = FASTA_FUSION_MERGE.out.ch_fusions_id
}