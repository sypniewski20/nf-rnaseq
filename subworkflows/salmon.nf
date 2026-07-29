include { SALMON_QUANT; SALMON_INDEX_FUSION; SALMON_INDEX } from '../modules/salmon.nf'

workflow salmon_workflow {

    take:
        ch_fq
        fusions_mode      // '1' = fusion-aware index, '0' = plain index from config fasta
        ch_fusion_fasta   // only read when fusions_mode == '1'

    main:

        if (fusions_mode == '1') {
            SALMON_INDEX_FUSION(ch_fusion_fasta, params.fasta_transcript, params.fasta_genome)
            ch_salmon_index = SALMON_INDEX_FUSION.out
        } else {
            SALMON_INDEX(params.fasta_transcript, params.fasta_genome)
            ch_salmon_index = SALMON_INDEX.out
        }

        SALMON_QUANT(ch_fq, ch_salmon_index)

    emit:

        // standardised outputs
        ch_salmon_quant = SALMON_QUANT.out.ch_quant
        ch_salmon_multiqc = SALMON_QUANT.out.ch_multiqc
}