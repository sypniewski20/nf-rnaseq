process rMATS_prep {
    publishDir "${params.outfolder}/${params.runID}/rmats/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'rmats'
    label 'medium'
    input:
        tuple val(sample), path(bam), path(bai)
    output:
        path("*")
    script:
        """

        # Placeholder for any preprocessing steps needed for rMATS

        """
}

process rMats_post {
    publishDir "${params.outfolder}/${params.runID}/rmats/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'rmats'
    label 'medium'
    input:
        tuple val(sample), path(bam), path(bai)
    output:
        path("*")
    script:
        """

        # Placeholder for any postprocessing steps needed for rMATS

        """
}