#!/usr/bin/awk -f
#
# fasta_extract.awk
#
# Extracts the fusion_transcript sequence column from an Arriba fusions.tsv
# file and writes it out as FASTA, stripping Arriba's annotation characters
# ( ) ^ $ from the sequence (same characters draw_fusions.R strips before
# rendering).
#
# Column positions are looked up by header name rather than hardcoded, so
# this keeps working even if Arriba changes column order between versions.
#
# Usage:
#   awk -F'\t' -f fasta_extract.awk fusions.tsv > fusions.fasta
BEGIN {
    OFS = "\t"
}
NR == 1 {
    # Build a name -> column index map from the header row.
    for (i = 1; i <= NF; i++) {
        col[$i] = i
    }
    if (!("transcript_id1" in col) || !("transcript_id2" in col) || !("fusion_transcript" in col) ||
        !("breakpoint1" in col) || !("breakpoint2" in col)) {
        print "ERROR: could not find transcript_id1 / transcript_id2 / breakpoint1 / breakpoint2 / fusion_transcript columns in header" > "/dev/stderr"
        exit 1
    }
    next
}
{
    seq = $(col["fusion_transcript"])
    gsub(/[()^$]/, "", seq)
    if (seq == "" || seq == ".") next   # skip missing/empty sequences
    if ($(col["transcript_id1"]) == "." || $(col["transcript_id2"]) == ".") next  # skip fusions missing a transcript ID on either side
    if (length(seq) < 31) next          # skip sequences shorter than salmon's default k-mer size (31bp);
                                         # these can't be indexed properly and have been observed to
                                         # trigger out-of-bounds panics in salmon's selective-alignment engine
    header = ">" $(col["transcript_id1"]) "-" $(col["transcript_id2"]) "_" $(col["breakpoint1"]) "-" $(col["breakpoint2"])
    print header
    print seq
}