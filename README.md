# nf-rnaseq

A Nextflow (DSL2) RNA-seq pipeline for clinical IVD germline analysis: QC → STAR alignment → optional Arriba fusion calling → Salmon quantification → MultiQC report.

## Pipeline overview

```mermaid
flowchart LR
    A[FASTQ samplesheet] --> B[fastp + FastQC]
    B --> C[STAR alignment + MarkDuplicates]
    C -->|fusions_mode=1| D[Arriba fusion calling]
    D --> E[Fusion transcript FASTA]
    C -->|fusions_mode=0| F[Empty FASTA placeholder]
    E --> G[Salmon: fusion-aware index + quant]
    F --> G
    B --> H[MultiQC]
    C --> H
    G --> H
    H --> I[MultiQC report]
```

When `fusions_mode = 1`, Arriba detects gene fusions from the STAR alignment and the predicted fusion transcripts are spiked into the Salmon index so quantification accounts for them. When `fusions_mode = 0`, Salmon builds a plain transcriptome+genome index (no fusion sequences added).

## Requirements

- [Nextflow](https://www.nextflow.io/) (DSL2; tested for compatibility with the strict syntax parser introduced as default in 26.04)
- [Singularity](https://sylabs.io/singularity/) / Apptainer
- `make`, `wget`, `curl` (for reference/container setup)

## Setup

Reference genomes, annotation, and container images are built via the `Makefile` and are **not** included in this repository.

```bash
make all
```

This runs, in order:

| Step | Target | What it does |
|---|---|---|
| 1 | `containers` | Builds the `qc`, `rnaseq`, and `arriba` Singularity images from `deployment/singularity/def/*.def` |
| 2 | `download_refs` | Downloads and decompresses the GENCODE genome FASTA, transcript FASTA, and GTF |
| 3 | `download_ctat` | Downloads the CTAT resource library (for STAR-Fusion; not currently wired into the pipeline) |
| 4 | `download_arriba_blacklist` | Downloads and lifts over the Arriba blacklist to UCSC chromosome naming |
| 5 | `STAR-index` | Builds the STAR genome index |
| 6 | `salmon-index` | Builds a plain (non-fusion) Salmon decoy-aware index |

Individual targets can be run on their own, e.g. `make containers` or `make STAR-index`.

## Running the pipeline

```bash
nextflow run main.nf \
  --samplesheet samplesheet.csv \
  --fusions_mode 1 \
  -profile singularity
```

### Samplesheet format

CSV with a header row:

```csv
sampleID,R1,R2
sample1,reads/sample1_R1.fastq.gz,reads/sample1_R2.fastq.gz
sample2,reads/sample2_R1.fastq.gz,reads/sample2_R2.fastq.gz
```

### Key parameters

| Parameter | Required | Description |
|---|---|---|
| `samplesheet` | yes | Path to the samplesheet CSV (see format above) |
| `fusions_mode` | yes | `1` to run Arriba fusion calling + fusion-aware Salmon quant, `0` to skip fusion calling |
| `outfolder` | no | Output directory (default: `results`) |
| `runID` | no | Run identifier used to namespace outputs (default: timestamp) |
| `fasta_genome` | no | Reference genome FASTA |
| `fasta_transcript` | no | Reference transcript FASTA |
| `gtf` | no | Reference GTF annotation |
| `star_index_dir` | no | Path to a pre-built STAR index |
| `arriba_blacklist` | no | Path to the Arriba blacklist TSV |
| `singularity_path` | no | Directory containing the built `.sif` images |

All defaults point at the paths produced by `make all` (see `nextflow.config`).

## Output structure

```
results/<runID>/
├── fastp/<sample>/
├── fastqc/<sample>/
├── STAR/<sample>/
├── arriba/<sample>/          (fusions_mode=1 only)
├── salmon/<sample>/
└── multiqc/
```

Execution reports (timeline, trace, DAG) are written to `results/<runID>/logs/`.

## Repository layout

```
main.nf                  Entry workflow
nextflow.config           Parameters, resource labels, container assignments
subworkflows/             qc, star, arriba, salmon subworkflows
modules/                  Individual process definitions
bin/                      Helper scripts (e.g. fasta_extract.awk)
deployment/               Container definitions and reference-build assets
Makefile                  Reference download / index / container build automation
```