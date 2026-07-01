include { SALMON_QUANT; SALMON_INDEX_FUSION } from '../modules/salmon.nf'

workflow salmon_workflow {

    take:
        ch_fq
        ch_fusion_fasta

    main:

        SALMON_INDEX_FUSION(ch_fusion_fasta, params.fasta_transcript, params.fasta_genome)
        SALMON_QUANT(ch_fq, SALMON_INDEX_FUSION.out)
    
    emit:

        // standardised outputs
        ch_salmon_quant = SALMON_QUANT.out.ch_quant
        ch_salmon_multiqc = SALMON_QUANT.out.ch_multiqc
}