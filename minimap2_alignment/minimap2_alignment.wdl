version 1.0

workflow minimap2_alignment {
    meta {
        description: "Aligns PacBio HiFi reads to a reference genome using minimap2 and produces a sorted, indexed BAM file"
        version: "0.0.1"
        author: "DNAstack Bioinformatics Team"
        email: "bioinformatics@dnastack.com"
        outputs: {
            sorted_bam: "Coordinate-sorted aligned BAM file",
            sorted_bam_index: "Index file (.bai) for the sorted BAM",
        }
    }

    parameter_meta {
        fastq: {
            help: "PacBio HiFi FASTQ file (gzip-compressed or uncompressed)",
        }
        reference_fasta: {
            help: "Reference genome FASTA file",
        }
        sample_id: {
            help: "Sample identifier used for output file names and read group",
        }
        threads: {
            help: "Number of CPU threads for alignment and sorting",
        }
        container_registry: {
            help: "Container registry base URL",
        }
    }

    input {
        File fastq
        File reference_fasta
        String sample_id
        Int threads = 16
        String container_registry = "us-central1-docker.pkg.dev/cool-benefit-817/workflow-images"
    }

    call align_reads { input:
        fastq = fastq,
        reference_fasta = reference_fasta,
        sample_id = sample_id,
        threads = threads,
        container_registry = container_registry,
    }

    call sort_and_index { input:
        aligned_bam = align_reads.aligned_bam,
        sample_id = sample_id,
        threads = threads,
        container_registry = container_registry,
    }

    output {
        File sorted_bam = sort_and_index.sorted_bam
        File sorted_bam_index = sort_and_index.sorted_bam_index
    }
}

task align_reads {
    meta {
        description: "Align PacBio HiFi reads to a reference genome using minimap2"
        citation: "Li H. (2018) \"Minimap2: pairwise alignment for nucleotide sequences.\" Bioinformatics, 34(18):3094-3100. doi:10.1093/bioinformatics/bty191"
        tool: "minimap2"
        tool_version: "2.28"
        outputs: {
            aligned_bam: "Unsorted aligned BAM file",
        }
    }

    parameter_meta {
        fastq: {
            help: "PacBio HiFi FASTQ file (gzip-compressed or uncompressed)",
        }
        reference_fasta: {
            help: "Reference genome FASTA file",
        }
        sample_id: {
            help: "Sample identifier used to name output files and read group",
        }
        threads: {
            help: "Number of CPU threads for minimap2",
        }
        container_registry: {
            help: "Container registry base URL",
        }
    }

    input {
        File fastq
        File reference_fasta
        String sample_id
        Int threads = 16
        String container_registry
    }

    Int disk_size = ceil((size(fastq, "GB") + size(reference_fasta, "GB")) * 2 + 50)
    Int memory_gb = threads * 4

    command <<<
        set -euo pipefail

        minimap2 \
            -ax map-hifi \
            -t ~{threads} \
            -R "@RG\tID:~{sample_id}\tSM:~{sample_id}\tPL:PACBIO" \
            "~{reference_fasta}" \
            "~{fastq}" \
        | samtools view -b - \
        > "~{sample_id}.bam"
    >>>

    output {
        File aligned_bam = "~{sample_id}.bam"
    }

    runtime {
        docker: "~{container_registry}/minimap2:2.28"
        cpu: threads
        memory: "~{memory_gb} GB"
        disks: "local-disk ~{disk_size} SSD"
        disk: "~{disk_size} GB"
        preemptible: 3
    }
}

task sort_and_index {
    meta {
        description: "Sort a BAM file by coordinate and generate an index using samtools"
        citation: "Danecek P, et al. (2021) \"Twelve years of SAMtools and BCFtools.\" GigaScience, 10(2):giab008. doi:10.1093/gigascience/giab008"
        tool: "samtools"
        tool_version: "1.21"
        outputs: {
            sorted_bam: "Coordinate-sorted BAM file",
            sorted_bam_index: "Index (.bai) for the sorted BAM file",
        }
    }

    parameter_meta {
        aligned_bam: {
            help: "Unsorted aligned BAM file from align_reads",
        }
        sample_id: {
            help: "Sample identifier used for output file names",
        }
        threads: {
            help: "Number of CPU threads for samtools sort",
        }
        container_registry: {
            help: "Container registry base URL",
        }
    }

    input {
        File aligned_bam
        String sample_id
        Int threads = 16
        String container_registry
    }

    Int disk_size = ceil(size(aligned_bam, "GB") * 3 + 20)

    command <<<
        set -euo pipefail

        samtools sort \
            -@ ~{threads} \
            -o "~{sample_id}.sorted.bam" \
            "~{aligned_bam}"

        samtools index "~{sample_id}.sorted.bam"
    >>>

    output {
        File sorted_bam = "~{sample_id}.sorted.bam"
        File sorted_bam_index = "~{sample_id}.sorted.bam.bai"
    }

    runtime {
        docker: "~{container_registry}/samtools:1.21"
        cpu: threads
        memory: "16 GB"
        disks: "local-disk ~{disk_size} SSD"
        disk: "~{disk_size} GB"
        preemptible: 3
    }
}
