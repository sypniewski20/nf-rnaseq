include { STAR_ALIGNMENT; MARK_DUPLICATES; STAR_FUSION } from '../modules/star.nf'

// ==========================
// MULTIQC
// ==========================
workflow star_workflow {

    take:
        ch_fq
    main:


        STAR_ALIGNMENT(ch_fq, params.star_index_dir)
        // MARK_DUPLICATES(STAR_ALIGNMENT.out.ch_bam)

        STAR_FUSION(STAR_ALIGNMENT.out.ch_junction, params.ctat_resource_lib_dir)
    
    emit:
        // ch_bam      = MARK_DUPLICATES.out.ch_bam
        ch_star_multiqc = STAR_ALIGNMENT.out.ch_star_multiqc
        // ch_metrics  = MARK_DUPLICATES.out.ch_metrics
}