include { FASTP_PROCESSING; FASTQC; MULTIQC } from '../modules/seqQC.nf'

workflow fastq_QC_workflow {
    take: samplesheet_ch
    main:
        fastp_ch = FASTP_PROCESSING(samplesheet_ch)
        fastqc_ch = FASTQC(samplesheet_ch)
    emit:
        fastq_trimmed = fastp_ch.fastq_filtered
        fastp_logs = fastp_ch.fastp_log
        fastqc_reports = fastqc_ch
}

workflow multiqc_workflow {
    take: input_ch
    main:
        MULTIQC(input_ch)
}