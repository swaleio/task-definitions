---
name: FastQC
description: Runs a Bash script with FastQC on PATH. Report on the quality of sequencing reads.
category: science
inputs:
  script:
    description: The Bash script to run; fastqc is on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/swaleio/fastqc:0.13.0-r1
  image: docker.io/swaleio/fastqc@sha256:436086936c932f0369df981eb1b80fb41d865aeb55d4a22070845ce8a2774781
  args:
    - bash
    - -c
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# FastQC

The `bash` task with
[FastQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/)
installed: writes your `script` to a file and executes it with `bash`, with
`fastqc` on `PATH`. FastQC reads FASTQ, SAM or BAM files and writes, for each
one, an HTML report and a zip of data tables on per-base quality, GC content,
duplication, overrepresented sequences and adapter content. It is Bioconda's
build, with the Java runtime it needs.

Read the files from and write the reports into the shared workspace
(`$WORKFLOW_STORAGE`), so an earlier task's download is the input and a later
task (`multiqc`, `swale-push`) picks up the reports. `--outdir` must name a
directory that exists. The script starts in the task's private scratch
(`$WORKFLOW_TASK_STORAGE`), which is local disk, for intermediates.

## Inputs

| Input | Required | Description |
|-------|----------|-------------|
| `script` | yes | The Bash script to run. Self-contained; parameterize only with trusted workflow expressions. |

## Outputs

None. Append `key=value` lines to `$WORKFLOW_TASK_OUTPUT` from a task that
declares outputs; this generic task declares none.

## Compute

**CPU.** FastQC runs up to four threads per file and `--threads` in all, 4 by
default and never more than the task has cores, and gives each file 512 MB of
memory unless `--memory` sets more. It needs no GPU, so scheduling it on a GPU
compute type wastes money.

## Example

Fetch a paired-end run from the European Nucleotide Archive, a phage lambda
genome sequenced on Illumina (run SRR17327644, about 52,000 read pairs of
100 bases, 6 MB), and report on both reads. Data in the archive is shared
without restrictive licensing, under
[EMBL-EBI's terms of use](https://www.ebi.ac.uk/about/terms-of-use).

```yaml
name: Check read quality
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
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
      check:
        name: Check quality
        uses: swaleio/fastqc
        start_on:
          - read_1
          - read_2
        args:
          script: |
            set -euo pipefail
            mkdir -p "$WORKFLOW_STORAGE/fastqc"
            fastqc --quiet --outdir "$WORKFLOW_STORAGE/fastqc" \
              "$WORKFLOW_STORAGE/reads/SRR17327644_1.fastq.gz" \
              "$WORKFLOW_STORAGE/reads/SRR17327644_2.fastq.gz"
```

Later tasks read `SRR17327644_1_fastqc.html` and `SRR17327644_1_fastqc.zip`,
and the same for read 2, in `${{env.WORKFLOW_STORAGE}}/fastqc`; see `multiqc`
for gathering them with other tools' reports.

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
