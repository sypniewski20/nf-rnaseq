include { STAR_ALIGNMENT; MARK_DUPLICATES } from '../modules/star.nf'

workflow star_workflow {

    take:
        ch_fq
    main:


        STAR_ALIGNMENT(ch_fq, params.star_index_dir)
        MARK_DUPLICATES(STAR_ALIGNMENT.out.ch_bam)
    
    emit:
        ch_star_multiqc = STAR_ALIGNMENT.out.ch_star_multiqc
        ch_bam = MARK_DUPLICATES.out.ch_bam
}