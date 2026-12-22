---
name: fastp
description: Runs a Bash script with fastp on PATH. Trim, filter and quality-check sequencing reads.
category: science
inputs:
  script:
    description: The Bash script to run; fastp is on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/swaleio/fastp:1.4.0-r1
  image: docker.io/swaleio/fastp@sha256:18cb57352f0d302d90e50e09587ac727134b7931f0cbd29ee8f470801f650640
  args:
    - bash
    - -c
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# fastp

The `bash` task with [fastp](https://github.com/OpenGene/fastp) installed:
writes your `script` to a file and executes it with `bash`, with `fastp` on
`PATH`. In one pass, fastp trims adapters and low-quality bases from single or
paired FASTQ reads, drops the reads that fail its filters, and writes a JSON
and an HTML report on read quality before and after. It is Bioconda's build.

Read the reads from and write the trimmed reads into the shared workspace
(`$WORKFLOW_STORAGE`), so an earlier task's download is the input and a later
task (`bowtie2`, `multiqc`) picks up the output. The script starts in the
task's private scratch (`$WORKFLOW_TASK_STORAGE`), which is local disk, for
intermediates.

## Inputs

| Input | Required | Description |
|-------|----------|-------------|
| `script` | yes | The Bash script to run. Self-contained; parameterize only with trusted workflow expressions. |

## Outputs

None. Append `key=value` lines to `$WORKFLOW_TASK_OUTPUT` from a task that
declares outputs; this generic task declares none.

## Compute

**CPU.** fastp runs `--thread` worker threads, 3 by default and never more than
the task has cores; pass `"$(nproc)"` to use them all. It needs no GPU, so
scheduling it on a GPU compute type wastes money.

## Example

Fetch a paired-end run from the European Nucleotide Archive, a phage lambda
genome sequenced on Illumina (run SRR17327644, about 52,000 read pairs of
100 bases, 6 MB), and trim it. Data in the archive is shared without
restrictive licensing, under
[EMBL-EBI's terms of use](https://www.ebi.ac.uk/about/terms-of-use).

```yaml
name: Trim paired reads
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
```

fastp prints its summary to the task's log. Later tasks read the trimmed reads
and the reports in `${{env.WORKFLOW_STORAGE}}/trimmed`; see `bowtie2` for
aligning them and `multiqc` for gathering the report with others.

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
