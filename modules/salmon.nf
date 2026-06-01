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
