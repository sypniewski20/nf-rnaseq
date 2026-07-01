include { STAR_ALIGNMENT; MARK_DUPLICATES } from '../modules/star.nf'
include { ARRIBA; ARRIBA_FASTA; FASTA_FUSION_MERGE } from '../modules/arriba.nf'

// ==========================
// MULTIQC
// ==========================
workflow star_workflow {

    take:
        ch_fq
    main:


        STAR_ALIGNMENT(ch_fq, params.star_index_dir)
        MARK_DUPLICATES(STAR_ALIGNMENT.out.ch_bam)

        ARRIBA(MARK_DUPLICATES.out.ch_bam, params.arriba_blacklist, params.fasta_genome, params.gtf)
        ARRIBA_FASTA(ARRIBA.out.fusions)
        FASTA_FUSION_MERGE(ARRIBA_FASTA.out, params.fasta_genome)
    
    emit:
        ch_star_multiqc = STAR_ALIGNMENT.out.ch_star_multiqc
        fusion_fasta = FASTA_FUSION_MERGE.out
}