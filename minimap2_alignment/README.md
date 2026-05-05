# minimap2_alignment

Aligns PacBio HiFi reads to a reference genome using minimap2 and produces a coordinate-sorted, indexed BAM file.

## Tools

| Tool | Version | Citation |
|---|---|---|
| minimap2 | 2.28 | Li H. (2018) *Bioinformatics* 34(18):3094-3100. [doi:10.1093/bioinformatics/bty191](https://doi.org/10.1093/bioinformatics/bty191) |
| samtools | 1.21 | Danecek P, et al. (2021) *GigaScience* 10(2):giab008. [doi:10.1093/gigascience/giab008](https://doi.org/10.1093/gigascience/giab008) |

## Pipeline

```
FASTQ (HiFi) + Reference FASTA
          │
    align_reads
    (minimap2 -ax map-hifi → unsorted BAM)
          │
    sort_and_index
    (samtools sort + samtools index)
          │
    sorted BAM + .bai index
```

## Inputs

| Name | Type | Required | Default | Description |
|---|---|---|---|---|
| `fastq` | File | Yes | — | PacBio HiFi FASTQ (gzip-compressed or uncompressed) |
| `reference_fasta` | File | Yes | — | Reference genome FASTA |
| `sample_id` | String | Yes | — | Sample identifier; used for output file names and `@RG` read group |
| `threads` | Int | No | 16 | CPU threads for alignment and sorting |
| `container_registry` | String | No | `us-central1-docker.pkg.dev/cool-benefit-817/workflow-images` | Container registry base URL |

## Outputs

| Name | Type | Description |
|---|---|---|
| `sorted_bam` | File | Coordinate-sorted aligned BAM (`<sample_id>.sorted.bam`) |
| `sorted_bam_index` | File | BAM index (`<sample_id>.sorted.bam.bai`) |

## Container requirements

The `minimap2:2.28` image must include **both minimap2 and samtools**, as the alignment task pipes minimap2 SAM output through `samtools view -b`. The `samtools:1.21` image requires only samtools.

## How to run

### Local (sprocket)

```bash
# Validate inputs
sprocket validate minimap2_alignment.wdl inputs.json

# Run
sprocket run minimap2_alignment.wdl inputs.json
```

### Cromwell (GCP)

```bash
cromshell submit \
  minimap2_alignment.wdl \
  inputs.json \
  options.json
```

### Example inputs.json

```json
{
  "minimap2_alignment.fastq": "gs://my-bucket/sample1.hifi.fastq.gz",
  "minimap2_alignment.reference_fasta": "gs://my-bucket/GRCh38.fa",
  "minimap2_alignment.sample_id": "sample1",
  "minimap2_alignment.threads": 16
}
```
