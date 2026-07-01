#!/usr/bin/env nextflow

nextflow.enable.dsl = 2

// ============================================================
// CLINICAL IVD GERMLINE PIPELINE
// ============================================================
include { fastq_QC_workflow; multiqc_workflow }     from './subworkflows/qc.nf'
include { star_workflow }      from './subworkflows/star.nf' 
include { salmon_workflow }     from './subworkflows/salmon.nf'

// def run_modes = params.run_mode?.split(',')*.trim()

def readSamplesheet(samplesheet) {
    return Channel
        .fromPath(samplesheet)
        .splitCsv(header: true, strip: true)
        .map { row ->

            tuple(
                row.sampleID,
                file(row.R1, checkIfExists: true),
                file(row.R2, checkIfExists: true)
            )
        }
}

def readBam(bam_sheet) {

    Channel
        .fromPath(bam_sheet)
        .splitCsv(header: true, sep: ',')
        .map { row ->
            tuple(
                row.sampleID,
                file(row.bam, checkIfExists: true),
                file(row.bai, checkIfExists: true)
            )
        }
}

workflow {
    // -- Read samplesheet --
    samplesheet_ch = readSamplesheet(params.samplesheet)

    // -- Run QC --
    qc_ch = fastq_QC_workflow(samplesheet_ch)

    // -- Run STAR --
    star_workflow(qc_ch.fastq_trimmed)

    // -- Run Salmon --
    salmon_workflow(qc_ch.fastq_trimmed,
                    star_workflow.out.fusion_fasta)

    // -- Run MultiQC --
    ch_multiqc = qc_ch.fastp_logs
        .mix(qc_ch.fastqc_reports, 
            star_workflow.out.ch_star_multiqc, 
            salmon_workflow.out.ch_salmon_multiqc)
        .collect()
    
    multiqc_workflow(ch_multiqc)
    
}