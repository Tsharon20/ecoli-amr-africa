# Predicting resistance from genes in African E. coli genomes

Status: week 1 of 6. Nothing here is a result yet.

## Question

Can gene content predict phenotypic resistance in African *E. coli* genomes, and does the prediction still hold for sequence types the model has not seen?

## Data (to be confirmed in week 1)

- ENA project PRJEB29739: South-West Nigeria bloodstream E. coli, 68 isolates sequenced, 67 with susceptibility results.
- EMBL-EBI AMR Portal records for Sub-Saharan African E. coli with linked phenotype and genotype.
- Overlaps between the two sets are removed before modelling.

## Plan

1. Environment, accession list, download, read QC
2. Assembly and assembly QC
3. AMRFinderPlus, MLST, plasmid typing, one isolate-by-gene table
4. Tree and exploratory plots
5. Baseline rule vs. logistic regression / random forest, cross-validation grouped by sequence type
6. Write-up, tagged release, Zenodo DOI

## Reproduce

    mamba env create -f environment.yml
    conda activate ecoli-amr
    amrfinder -u          # download the AMRFinderPlus database
    bash scripts/01_fetch_metadata.sh PRJEB29739

## Limits (kept up to date as the work goes)

- Small sample, so the model may not beat the simple rule. That result will be reported as it is.
