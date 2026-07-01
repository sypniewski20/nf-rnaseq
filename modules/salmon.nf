process SALMON_INDEX_FUSION {
    publishDir "${params.outfolder}/${params.runID}/salmon_index", mode: 'copy'
    label 'core'
    label 'large'

    input:
        path(fusion_fasta)
        path(transcriptome_fasta)
        path(genome_fasta)       
    output:
        path("salmon_index_fusion")
    script:
    """

    grep "^>" ${genome_fasta} | cut -d " " -f 1 | sed 's/>//' > decoys.txt

    cat ${fusion_fasta} ${transcriptome_fasta} ${genome_fasta} > gentrome.fa

    salmon index \
        --transcripts gentrome.fa \
        --decoys decoys.txt \
        --index salmon_index_fusion \
        --gencode \
        --threads ${task.cpus}

    """
}

process SALMON_QUANT {
    publishDir "${params.outfolder}/${params.runID}/salmon/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'rnaseq'
    label 'medium'
    input:
        tuple val(sample), path(read_1), path(read_2)
        path(salmon_index_dir)
    output:
        path("${sample}_salmon/quant.sf"),      emit: ch_quant
        path("${sample}_salmon"),               emit: ch_multiqc
    script:
        """

        salmon quant -i ${salmon_index_dir} \
            -l A \
            -1 ${read_1} \
            -2 ${read_2} \
            -p ${task.cpus} \
            --validateMappings \
            -o ${sample}_salmon

        """
}
