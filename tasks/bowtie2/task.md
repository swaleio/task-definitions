---
name: Bowtie 2
description: Runs a Bash script with Bowtie 2 and SAMtools on PATH. Align sequencing reads to a reference.
category: science
inputs:
  script:
    description: The Bash script to run; bowtie2, bowtie2-build and samtools are on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/swaleio/bowtie2:2.5.5-r1
  image: docker.io/swaleio/bowtie2@sha256:6ac18dd54b4559a496de5a1f3df03eb8524f1386dadc74ac454f62a21d914a4f
  args:
    - bash
    - -c
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# Bowtie 2

The `bash` task with [Bowtie 2](https://github.com/BenLangmead/bowtie2) and
[SAMtools](https://www.htslib.org/) installed: writes your `script` to a file
and executes it with `bash`, with `bowtie2`, `bowtie2-build` and `samtools` on
`PATH`. `bowtie2-build` indexes a reference genome from FASTA, and `bowtie2`
aligns short reads to that index and writes SAM to standard output, so a pipe
into `samtools` turns it into a sorted BAM in the same step. Both are
Bioconda's builds.

Bowtie 2 prints its alignment summary to standard error. Redirect it to a file
(`2> sample.bowtie2.log`) to keep it, for example for `multiqc`, which reads
that file. Read the reference and the reads from, and write the index and the
alignments into, the shared workspace (`$WORKFLOW_STORAGE`), so a later task
picks them up. The script starts in the task's private scratch
(`$WORKFLOW_TASK_STORAGE`), which is local disk, for intermediates such as
`samtools sort`'s temporary files.

## Inputs

| Input | Required | Description |
|-------|----------|-------------|
| `script` | yes | The Bash script to run. Self-contained; parameterize only with trusted workflow expressions. |

## Outputs

None. Append `key=value` lines to `$WORKFLOW_TASK_OUTPUT` from a task that
declares outputs; this generic task declares none.

## Compute

**CPU.** `bowtie2` aligns on `--threads` threads and `bowtie2-build` indexes on
its own `--threads`, 1 by default for both; pass `"$(nproc)"` to use the task's
cores. It needs no GPU, so scheduling it on a GPU compute type wastes money.

## Example

Fetch the phage lambda reference genome and a paired-end run of a lambda
isolate sequenced on Illumina (run SRR17327644, about 52,000 read pairs of
100 bases, 6 MB) from the European Nucleotide Archive, index the genome, and
align the reads to it into a sorted, indexed BAM. Data in the archive is shared
without restrictive licensing, under
[EMBL-EBI's terms of use](https://www.ebi.ac.uk/about/terms-of-use).

```yaml
name: Align reads to a reference
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      reference:
        name: Fetch reference
        uses: swaleio/http-request
        args:
          url: https://www.ebi.ac.uk/ena/browser/api/fasta/J02459.1
          expected_status: "200"
          response_path: ${{env.WORKFLOW_STORAGE}}/reference/lambda.fasta
      read_1:
        name: Fetch read 1
        uses: swaleio/http-request
        args:
          url: https://ftp.sra.ebi.ac.uk/vol1/fastq/SRR173/044/SRR17327644/SRR17327644_1.fastq.gz
          expected_status: "200"
          response_path: ${{env.WORKFLOW_STORAGE}}/reads/SRR17327644_1.fastq.gz
      read_2:
        name: Fetch read 2
        uses: swaleio/http-request
        args:
          url: https://ftp.sra.ebi.ac.uk/vol1/fastq/SRR173/044/SRR17327644/SRR17327644_2.fastq.gz
          expected_status: "200"
          response_path: ${{env.WORKFLOW_STORAGE}}/reads/SRR17327644_2.fastq.gz
      align:
        name: Align
        uses: swaleio/bowtie2
        start_on:
          - reference
          - read_1
          - read_2
        args:
          script: |
            set -euo pipefail
            reads="$WORKFLOW_STORAGE/reads"
            index="$WORKFLOW_STORAGE/reference/lambda"
            out="$WORKFLOW_STORAGE/aligned"
            mkdir -p "$out"
            bowtie2-build --quiet --threads "$(nproc)" \
              "$WORKFLOW_STORAGE/reference/lambda.fasta" "$index"
            bowtie2 --local --threads "$(nproc)" -x "$index" \
              -1 "$reads/SRR17327644_1.fastq.gz" \
              -2 "$reads/SRR17327644_2.fastq.gz" \
              2> "$out/SRR17327644.bowtie2.log" \
              | samtools sort -@ "$(nproc)" -o "$out/SRR17327644.bam" -
            samtools index "$out/SRR17327644.bam"
            cat "$out/SRR17327644.bowtie2.log"
```

More than a quarter of these reads run into adapter sequence at their ends.
`--local` lets Bowtie 2 clip the ends that do not match, so 98% of the reads
align, against 79% in its default end-to-end mode; trimming the reads with
`fastp` first does the same for end-to-end alignment. Later tasks read the
sorted BAM, its index and Bowtie 2's summary in
`${{env.WORKFLOW_STORAGE}}/aligned`, and can reuse the index in
`${{env.WORKFLOW_STORAGE}}/reference`; see `samtools` for working with the
alignments.

## Parameterizing

This task declares only `script`, so there are no extra args to pass. To feed a
value into the script, declare it under the task's `env` in the workflow (for
example `SAMPLE: ${{ tasks.x.outputs.y }}`) and read it as a variable
(`"$SAMPLE"`), or interpolate a **trusted** workflow expression —
`${{ inputs.x }}` or `${{ tasks.x.outputs.y }}` — into the script text. Never
interpolate an **untrusted** value into the script text: it is executed as
shell. Pass it through `env` instead, where the script reads it as data.

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
