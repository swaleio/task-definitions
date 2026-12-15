---
name: MultiQC
description: Runs a Bash script with MultiQC on PATH. Gather tools' QC reports into one HTML page.
category: science
inputs:
  script:
    description: The Bash script to run; multiqc is on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/multiqc/multiqc:v1.35
  image: docker.io/multiqc/multiqc@sha256:976be2094a3bc1dab7315ad03440d43aab09bf7756f84f3a92ef7ae1013e4bfd
  args:
    - bash
    - -lc
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# MultiQC

The `bash` task with [MultiQC](https://github.com/MultiQC/MultiQC) installed:
writes your `script` to a file and executes it with `bash`, with `multiqc` on
`PATH`. MultiQC searches the directories you give it for the reports and logs
other tools wrote, such as fastp's JSON, FastQC's zips, Bowtie 2's summary and
samtools' `stats`, and gathers them, sample by sample, into one HTML report
and a directory of data tables. It runs MultiQC's own image.

Point it at the shared workspace (`$WORKFLOW_STORAGE`), where earlier tasks
left their reports, and write the report there too, so a later task
(`swale-push`) can publish it. The script starts in the task's private scratch
(`$WORKFLOW_TASK_STORAGE`), which is local disk, for intermediates.

## Inputs

| Input | Required | Description |
|-------|----------|-------------|
| `script` | yes | The Bash script to run. Self-contained; parameterize only with trusted workflow expressions. |

## Outputs

None. Append `key=value` lines to `$WORKFLOW_TASK_OUTPUT` from a task that
declares outputs; this generic task declares none.

## Compute

**CPU.** MultiQC reads the report files other tools wrote and renders one
page, which takes little compute. It needs no GPU, so scheduling it on a GPU
compute type wastes money.

## Example

Fetch a paired-end run from the European Nucleotide Archive, a phage lambda
genome sequenced on Illumina (run SRR17327644, about 52,000 read pairs of
100 bases, 6 MB), check it with `fastqc` and trim it with `fastp` at the same
time, then gather both tools' reports into one. Data in the archive is shared
without restrictive licensing, under
[EMBL-EBI's terms of use](https://www.ebi.ac.uk/about/terms-of-use).

```yaml
name: Gather read quality reports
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
      trim:
        name: Trim
        uses: swaleio/fastp
        start_on:
          - read_1
          - read_2
        args:
          script: |
            set -euo pipefail
            reads="$WORKFLOW_STORAGE/reads"
            out="$WORKFLOW_STORAGE/trimmed"
            mkdir -p "$out"
            fastp \
              --in1 "$reads/SRR17327644_1.fastq.gz" \
              --in2 "$reads/SRR17327644_2.fastq.gz" \
              --out1 "$out/SRR17327644_1.fastq.gz" \
              --out2 "$out/SRR17327644_2.fastq.gz" \
              --detect_adapter_for_pe \
              --thread "$(nproc)" \
              --json "$out/SRR17327644.fastp.json" \
              --html "$out/SRR17327644.fastp.html"
      report:
        name: Report
        uses: swaleio/multiqc
        start_on:
          - check
          - trim
        args:
          script: |
            set -euo pipefail
            multiqc --outdir "$WORKFLOW_STORAGE/report" \
              "$WORKFLOW_STORAGE/fastqc" "$WORKFLOW_STORAGE/trimmed"
```

Later tasks read the report at
`${{env.WORKFLOW_STORAGE}}/report/multiqc_report.html` and its data tables in
`${{env.WORKFLOW_STORAGE}}/report/multiqc_data`.

## Parameterizing

This task declares only `script`, so there are no extra args to pass. To feed a
value into the script, declare it under the task's `env` in the workflow (for
example `TITLE: ${{ inputs.title }}`) and read it as a variable (`"$TITLE"`),
or interpolate a **trusted** workflow expression — `${{ inputs.x }}` or
`${{ tasks.x.outputs.y }}` — into the script text. Never interpolate an
**untrusted** value into the script text: it is executed as shell. Pass it
through `env` instead, where the script reads it as data.

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
