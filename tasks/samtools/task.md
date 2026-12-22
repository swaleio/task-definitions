---
name: SAMtools
description: Runs a Bash script with SAMtools on PATH. Sort, index, filter and summarize alignments.
category: science
inputs:
  script:
    description: The Bash script to run; samtools, bgzip and tabix are on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/swaleio/samtools:1.25-r1
  image: docker.io/swaleio/samtools@sha256:73fd263b17ee59a737ac0c6c41226ce38aeeacbd606d3fc080cc2846bff7f734
  args:
    - bash
    - -c
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# SAMtools

The `bash` task with [SAMtools](https://www.htslib.org/) installed: writes
your `script` to a file and executes it with `bash`, with `samtools`, `bgzip`
and `tabix` on `PATH`. SAMtools is a suite of subcommands for alignments in
SAM, BAM and CRAM: `sort`, `index`, `view` to filter and convert, `markdup`,
`flagstat`, `stats`, `coverage`, `depth`, `faidx` for FASTA references, and
more. It is Bioconda's build.

Read the alignments from and write the results into the shared workspace
(`$WORKFLOW_STORAGE`), so an aligner's output is the input and a later task
(`multiqc`, `swale-push`) picks up the results. The script starts in the
task's private scratch (`$WORKFLOW_TASK_STORAGE`), which is local disk, where
`samtools sort` and `samtools collate` write their temporary files.

## Inputs

| Input | Required | Description |
|-------|----------|-------------|
| `script` | yes | The Bash script to run. Self-contained; parameterize only with trusted workflow expressions. |

## Outputs

None. Append `key=value` lines to `$WORKFLOW_TASK_OUTPUT` from a task that
declares outputs; this generic task declares none.

## Compute

**CPU.** Most subcommands run on one thread; `-@` adds threads to those that
compress, decompress or sort, and `samtools sort` holds up to `-m` of reads in
memory per thread, 768 MB by default. It needs no GPU, so scheduling it on a
GPU compute type wastes money.

## Example

Align a paired-end run of a phage lambda isolate sequenced on Illumina (run
SRR17327644, about 52,000 read pairs of 100 bases, 6 MB) to the lambda
reference genome with `bowtie2`, both from the European Nucleotide Archive.
Then mark duplicate pairs with SAMtools, index the result, and summarize it.
Data in the archive is shared without restrictive licensing, under
[EMBL-EBI's terms of use](https://www.ebi.ac.uk/about/terms-of-use).

```yaml
name: Mark duplicates and summarize alignments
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
            mkdir -p "$WORKFLOW_STORAGE/aligned"
            bowtie2-build --quiet --threads "$(nproc)" \
              "$WORKFLOW_STORAGE/reference/lambda.fasta" "$index"
            bowtie2 --local --threads "$(nproc)" -x "$index" \
              -1 "$reads/SRR17327644_1.fastq.gz" \
              -2 "$reads/SRR17327644_2.fastq.gz" \
              | samtools view -b -o "$WORKFLOW_STORAGE/aligned/SRR17327644.unsorted.bam" -
      mark_duplicates:
        name: Mark duplicates
        uses: swaleio/samtools
        start_on:
          - align
        args:
          script: |
            set -euo pipefail
            aligned="$WORKFLOW_STORAGE/aligned"
            samtools collate -O -u "$aligned/SRR17327644.unsorted.bam" \
              | samtools fixmate -m -u - - \
              | samtools sort -u -@ "$(nproc)" - \
              | samtools markdup -@ "$(nproc)" - "$aligned/SRR17327644.bam"
            samtools index "$aligned/SRR17327644.bam"
            samtools flagstat "$aligned/SRR17327644.bam"
            samtools stats "$aligned/SRR17327644.bam" > "$aligned/SRR17327644.stats"
            samtools coverage "$aligned/SRR17327644.bam"
```

`fixmate -m` adds the mate scores `markdup` needs, which is why the reads are
grouped by name with `collate` first. Later tasks read the marked, sorted BAM,
its index and the `stats` file in `${{env.WORKFLOW_STORAGE}}/aligned`; see
`multiqc` for gathering the stats with other tools' reports.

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
