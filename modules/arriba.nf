process ARRIBA {
    publishDir "${params.outfolder}/${params.runID}/arriba/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'arriba'
    label 'large'
    input:
        tuple val(sample), path(bam), path(bai)
        path(blacklist)
        path(fasta)
        path(gtf)

    output:
        tuple val(sample), path("${sample}_fusions.tsv"), emit: fusions
        tuple val(sample), path("${sample}_discarded_fusions.tsv"), emit: discarded_fusions
        tuple val(sample), path("${sample}_fusions_high_confidence.tsv"), emit: fusions_high
    script:
    """
    arriba \
        -x ${bam} \
        -g ${gtf} \
        -a ${fasta} \
        -b ${blacklist} \
        -o ${sample}_fusions.tsv \
        -O ${sample}_discarded_fusions.tsv \
        -I

    awk -F'\t' 'NR==1 || \$15=="high"' ${sample}_fusions.tsv > ${sample}_fusions_high_confidence.tsv

    """
}

process ARRIBA_FASTA {
    publishDir "${params.outfolder}/${params.runID}/arriba/${sample}", mode: 'copy', overwrite: true
    tag "${sample}"
    label 'arriba'
    label 'large'
    input:
        tuple val(sample), path(fusions)
    output:
        path("${sample}_fusions.fasta")
    script:
    """

    fasta_extract.awk ${fusions} > ${sample}_fusions.fasta
    
    """
}

process FASTA_FUSION_MERGE {
    publishDir "${params.outfolder}/${params.runID}/arriba/fasta", mode: 'copy', overwrite: true
    label 'qc'
    label 'small'
    input:
        path(fusions_fasta)
    output:
        path("fusions_merged.fasta"), emit: ch_fusions_merged
        path("fusions_id.txt"), emit: ch_fusions_id
    script:
    """

    cat ${fusions_fasta} | \
    seqkit rmdup -s > "fusions_merged.fasta"
    grep '>' fusions_merged.fasta | sed 's/>//' > fusions_id.txt
    
    """
}