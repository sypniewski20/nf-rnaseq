#!/usr/bin/env nextflow

include { fastq_QC_workflow; multiqc_workflow } from './subworkflows/qc.nf'
include { star_workflow }                       from './subworkflows/star.nf'
include { arriba_workflow }                     from './subworkflows/arriba.nf'
include { salmon_workflow }                     from './subworkflows/salmon.nf'

// def run_modes = params.run_mode?.split(',')*.trim()

def readSamplesheet(samplesheet) {
    return channel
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
    return channel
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

    if (params.fusions_mode == null) {
        error "params.fusions_mode is required -- pass --fusions_mode 0 (no fusion calling) or --fusions_mode 1 (Arriba fusion calling)"
    }
    def fusions_mode = params.fusions_mode.toString()

    def ch_star_multiqc
    def ch_salmon_multiqc

    // -- Run STAR (+ Arriba when fusion calling is enabled) --
    if (fusions_mode == '1') {
        star_workflow(qc_ch.fastq_trimmed)
        arriba_workflow(star_workflow.out.ch_bam)

        salmon_workflow(qc_ch.fastq_trimmed,
                        fusions_mode,
                        arriba_workflow.out.fusion_fasta)

        ch_star_multiqc   = star_workflow.out.ch_star_multiqc
        ch_salmon_multiqc = salmon_workflow.out.ch_salmon_multiqc

    } else if (fusions_mode == '0') {
        star_workflow(qc_ch.fastq_trimmed)

        // no fusion calling -- salmon_workflow builds a plain index straight
        // from params.fasta_transcript / params.fasta_genome, so no fusion
        // fasta channel is needed here.
        salmon_workflow(qc_ch.fastq_trimmed,
                        fusions_mode,
                        channel.empty())

        ch_star_multiqc   = star_workflow.out.ch_star_multiqc
        ch_salmon_multiqc = salmon_workflow.out.ch_salmon_multiqc

    } else {
        error "params.fusions_mode must be '0' or '1' -- got: '${fusions_mode}'"
    }

    // -- Run MultiQC --
    ch_multiqc = qc_ch.fastp_logs
        .mix(qc_ch.fastqc_reports,
            ch_star_multiqc,
            ch_salmon_multiqc)
        .collect()

    multiqc_workflow(ch_multiqc)
}
