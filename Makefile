# -- Tools --
SINGULARITY ?= singularity
WGET        ?= wget -c
THREADS     ?= 8

# -- Versions --
GENCODE_VERSION := 44

# -- Dirs --
DEPLOYMENT_DIR := deployment
REF_DIR        := $(DEPLOYMENT_DIR)/reference
FASTA_DIR      := $(REF_DIR)/fasta
SIF_DIR        := $(DEPLOYMENT_DIR)/singularity/sif

# -- Files (Sources) --
GENOME_URL     := https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_$(GENCODE_VERSION)/GRCh38.p14.genome.fa.gz
TRANSCRIPT_URL := https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_$(GENCODE_VERSION)/gencode.v$(GENCODE_VERSION).transcripts.fa.gz
GTF_URL        := https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_$(GENCODE_VERSION)/gencode.v$(GENCODE_VERSION).chr_patch_hapl_scaff.annotation.gtf.gz
CTAT_URL       := https://data.broadinstitute.org/Trinity/CTAT_RESOURCE_LIB/GRCh38_gencode_v$(GENCODE_VERSION)_CTAT_lib_Oct292023.plug-n-play.tar.gz
ARRIBA_BL_URL  := https://github.com/suhrig/arriba/releases/download/v2.5.1/arriba_v2.5.1.tar.gz

# -- Local Paths (uncompressed) --
GENOME_FA   := $(FASTA_DIR)/$(patsubst %.gz,%,$(notdir $(GENOME_URL)))
GTF         := $(FASTA_DIR)/$(patsubst %.gz,%,$(notdir $(GTF_URL)))
TRANSCRIPTS := $(FASTA_DIR)/$(patsubst %.gz,%,$(notdir $(TRANSCRIPT_URL)))

# -- Images --
QC_SIF      := $(SIF_DIR)/qc.sif
RNA_SEQ_SIF := $(SIF_DIR)/rnaseq.sif
ARRIBA_SIF  := $(SIF_DIR)/arriba.sif

########################################################

.PHONY: all setup containers download_refs download_ctat download_arriba_blacklist index STAR-index salmon-index clean

all: setup index

setup: containers download_refs download_ctat download_arriba_blacklist

index: STAR-index salmon-index

# -- Step 1: Build Containers --
containers: $(QC_SIF) $(RNA_SEQ_SIF) $(ARRIBA_SIF)

$(SIF_DIR)/%.sif: $(DEPLOYMENT_DIR)/singularity/def/%.def
	mkdir -p $(SIF_DIR)
	$(SINGULARITY) build --fakeroot $@ $<

# -- Step 2: Download References --
# Downloads the .gz, then decompresses to produce the target
download_refs: $(GENOME_FA) $(GTF) $(TRANSCRIPTS)

$(FASTA_DIR)/%.gz:
	mkdir -p $(FASTA_DIR)
	$(WGET) -P $(FASTA_DIR) https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_$(GENCODE_VERSION)/$(notdir $@)

$(FASTA_DIR)/%: $(FASTA_DIR)/%.gz
	gunzip $<

# -- Step 3: STAR Index --
STAR-index: $(GENOME_FA) $(GTF) $(RNA_SEQ_SIF)
	mkdir -p $(REF_DIR)/star_index
	$(SINGULARITY) run $(RNA_SEQ_SIF) STAR \
		--runThreadN $(THREADS) \
		--runMode genomeGenerate \
		--genomeDir $(REF_DIR)/star_index \
		--genomeFastaFiles $(GENOME_FA) \
		--sjdbGTFfile $(GTF) \
		--sjdbOverhang 100

# -- Step 4: Salmon Index (Decoy-aware) --
salmon-index: $(GENOME_FA) $(TRANSCRIPTS) $(RNA_SEQ_SIF)
	mkdir -p $(REF_DIR)/salmon_index
	$(SINGULARITY) exec $(RNA_SEQ_SIF) bash -c "\
		grep '^>' $(GENOME_FA) | cut -d ' ' -f1 | sed 's/>//' > $(REF_DIR)/decoys.txt && \
		cat $(TRANSCRIPTS) $(GENOME_FA) > $(REF_DIR)/gentrome.fa && \
		salmon index \
			-t $(REF_DIR)/gentrome.fa \
			-d $(REF_DIR)/decoys.txt \
			-p $(THREADS) \
			-i $(REF_DIR)/salmon_index \
			--gencode"

# -- Step 5: Download CTAT Resource Library for STAR-Fusion --
download_ctat:
	mkdir -p $(REF_DIR)/ctat_resource_lib
	$(WGET) -P $(REF_DIR)/ctat_resource_lib $(CTAT_URL)
	tar -xzf $(REF_DIR)/ctat_resource_lib/$(notdir $(CTAT_URL)) \
		-C $(REF_DIR)/ctat_resource_lib \
		--strip-components=1
	rm $(REF_DIR)/ctat_resource_lib/$(notdir $(CTAT_URL))

# -- Step 6: Download ARriba Blacklist --
download_arriba_blacklist:
	mkdir -p $(REF_DIR)/arriba
	curl -L $(ARRIBA_BL_URL) \
	  | tar -xzf - -C $(REF_DIR)/arriba --strip-components=2 arriba_v2.5.1/database/blacklist_hg38_GRCh38_v2.5.1.tsv.gz
	zcat $(REF_DIR)/arriba/blacklist_hg38_GRCh38_v2.5.1.tsv.gz | sed 's/^\([0-9]\)/chr\1/' > $(REF_DIR)/arriba/ucsc_blacklist_hg38_GRCh38_v2.5.1.tsv

# -- Clean --
clean:
	rm -rf $(REF_DIR) $(SIF_DIR)