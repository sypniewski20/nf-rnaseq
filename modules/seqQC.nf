process FASTP_PROCESSING {
	publishDir "${params.outfolder}/${params.runID}/fastp/${sample}", pattern: "fastp.*", mode: 'copy', overwrite: true
	label 'qc'
	tag "${sample}"
	label 'medium'
	input:
		tuple val(sample), path(read_1), path(read_2)
	output:
		tuple val(sample), path("${sample}.filtered.R1.fq.gz"), path("${sample}.filtered.R2.fq.gz"), emit: fastq_filtered
		tuple path("${sample}_fastp.html"), path("${sample}_fastp.json"), emit: fastp_log
	script:
		"""
		fastp -i ${read_1} \
			  -I ${read_2} \
			  -o ${sample}.filtered.R1.fq.gz \
			  -O ${sample}.filtered.R2.fq.gz \
			  -t ${task.cpus} \
			  --html ${sample}_fastp.html \
			  --json ${sample}_fastp.json \
	  		  --detect_adapter_for_pe
		"""
}

process FASTQC {
	publishDir "${params.outfolder}/${params.runID}/fastqc/${sample}", mode: 'copy', overwrite: true
	tag "${sample}"
	label 'qc'
	label 'small'
	input:
		tuple val(sample), path(read_1), path(read_2)
	output:
		path("*")
	script:
		"""

		fastqc ${read_1} ${read_2} -t ${task.cpus}

		"""
}

process MULTIQC {
	publishDir "${params.outfolder}/${params.runID}/multiqc", mode: 'copy', overwrite: true
	label 'qc'
    label 'tiny'
	input:
		path(input)
	output:
		path("${params.runID}*")
	script:
		"""

		multiqc . --filename ${params.runID} --verbose

		"""
}

process MERGE_LANES {
	publishDir "${params.outfolder}/${params.runID}/fastq/${sample}", mode: 'copy', overwrite: true
	tag "${sample}"
	label 'rnaseq'
	label 'medium'
	input:
		tuple val(sample), path(read_1), path(read_2)
	output:
		tuple val(sample), path("${sample}.merged.R1.fq.gz"), path("${sample}.merged.R2.fq.gz")
	script:
		"""

		cat ${read_1} > ${sample}.merged.R1.fq.gz
		cat ${read_2} > ${sample}.merged.R2.fq.gz

		"""
}