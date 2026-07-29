process STAR_ALIGNMENT {
    publishDir "${params.outfolder}/${params.runID}/STAR/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'rnaseq'
    label 'xlarge'
    input:
        tuple val(sample), path(read_1), path(read_2)
        path(star_index_dir)
    output:
        tuple val(sample), path("${sample}_Aligned.sortedByCoord.out.bam"), path("${sample}_Aligned.sortedByCoord.out.bam.bai"), emit: ch_bam
        tuple val(sample), path("${sample}_Chimeric.out.junction"), emit: ch_junction
        tuple path("${sample}_Log.final.out"), path("${sample}_Log.out"), path("${sample}_SJ.out.tab"), emit: ch_star_multiqc
    script:
        """

        STAR --genomeDir ${star_index_dir} \
            --readFilesIn ${read_1} ${read_2} \
            --runThreadN ${task.cpus} \
            --outFileNamePrefix ${sample}_ \
            --readFilesCommand "gunzip -c" \
            --outSAMtype BAM SortedByCoordinate \
            --chimOutType WithinBAM SoftClip Junctions \
            --chimSegmentMin 12 \
            --chimJunctionOverhangMin 8 \
            --chimOutJunctionFormat 1 \
            --alignSJDBoverhangMin 10 \
            --alignMatesGapMax 100000 \
            --alignIntronMax 100000 \
            --alignSJstitchMismatchNmax 5 -1 5 5 \
            --outSAMattrRGline ID:${sample} SM:${sample} LB:${sample} PL:ILLUMINA PU:${sample} \
            --chimMultimapScoreRange 3 \
            --chimScoreJunctionNonGTAG -4 \
            --chimMultimapNmax 20 \
            --chimNonchimScoreDropMin 10 \
            --peOverlapNbasesMin 12 \
            --peOverlapMMp 0.1 \
            --alignInsertionFlush Right \
            --alignSplicedMateMapLminOverLmate 0 \
            --alignSplicedMateMapLmin 30

        samtools index ${sample}_Aligned.sortedByCoord.out.bam


        """
}

process MARK_DUPLICATES {
    publishDir "${params.outfolder}/${params.runID}/STAR/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'rnaseq'
    label 'medium'
    input:
        tuple val(sample), path(bam), path(bai)
    output:
        tuple val(sample), path("${sample}_marked.bam"), path("${sample}_marked.bam.bai"), emit: ch_bam
        path("${sample}_marked_metrics.txt"), emit: ch_metrics
    script:
        """

        gatk MarkDuplicates \
            -I ${bam} \
            -O ${sample}_marked.bam \
            -M ${sample}_marked_metrics.txt 

        samtools index ${sample}_marked.bam

        """
}

process STAR_FUSION {
    publishDir "${params.outfolder}/${params.runID}/STAR/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'rnaseq'
    label 'medium'
    input:
        tuple val(sample), path(junction)
        path(ctat_resource_lib_dir)
    output:
        path("${sample}_starfusion/star-fusion.fusion_predictions.tsv"), emit: ch_fusions
        path("${sample}_starfusion/star-fusion.fusion_predictions.abridged.tsv"), emit: ch_fusions_abridged
    script:
        """
        STAR-Fusion \
            --chimeric_junction ${junction} \
            --genome_lib_dir ${ctat_resource_lib_dir} \
            --output_dir ${sample}_starfusion \
            --CPU ${task.cpus}

        """
}