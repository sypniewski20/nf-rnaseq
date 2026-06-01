include { SALMON_QUANT } from '../modules/salmon.nf'

workflow salmon_workflow {

    take:
        ch_fq

    main:

        SALMON_QUANT(ch_fq, params.salmon_index_dir)
    
    emit:

        // standardised outputs
        ch_salmon_quant = SALMON_QUANT.out.ch_quant
        ch_salmon_multiqc = SALMON_QUANT.out.ch_multiqc
}